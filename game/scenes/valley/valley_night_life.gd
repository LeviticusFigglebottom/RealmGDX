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
static var planted_blind_watch := false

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

var _st: Dictionary = {}               # the state last seen (a load puts another one there)
var _held: Dictionary = {}             # person -> {a, walk, pace, done}
var _at := 0.0                         # seconds in the affair's step
var _near_s := 0.0
var _caller := 0                       # the guard who comes for the thief


static func of(lv: Node) -> ValleyNightLife:
	var zzt := Time.get_ticks_usec()
	return ValleyLife.of(lv).provider("night") as ValleyNightLife if lv != null else null


# ------------------------------------------------------------------ the world

static func _session(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session")


static func residents_of(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var d: Variant = lv.get(&"ai_director") if lv != null and is_instance_valid(lv) else null
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd residents_of:63")
	if d == null or not is_instance_valid(d):
		return null
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd residents_of:65")
	var r: Variant = (d as Object).get(&"residents")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd residents_of:66")
	return r as ValleyResidents if r != null and is_instance_valid(r) else null


static func law_of(lv: Node) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	return ValleyLaw.of(lv.get(&"session")) if lv != null and is_instance_valid(lv) else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func _dp(lv: Node) -> ValleyDeedsPresenter:
	var zzt := Time.get_ticks_usec()
	return lv.call(&"_deeds_presenter") as ValleyDeedsPresenter if lv.has_method(&"_deeds_presenter") else null


static func _pos(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _pos:83")
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else Vector3.INF


static func now(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return ValleyOrientation.visible_minute(lv)


static func _flat(a: Vector3, b: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(a.x - b.x, a.z - b.z).length()


func _store(lv: Node) -> Object:
	var zzt := Time.get_ticks_usec()
	return ValleyNight.store_of(_session(lv))


func _agent(lv: Node, person: int) -> ValleyResidents.Agent:
	var zzt := Time.get_ticks_usec()
	var r := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _agent:100")
	var s := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _agent:101")
	return r.agent(String((s.extra.get(person, {}) as Dictionary).get("key", ""))) if r != null and s != null else null


func _name(lv: Node, person: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(_store(lv).display_name(person)) if person != 0 else ""


func _say(lv: Node, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	if line == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _say:111")
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _say:112")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _say:113")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


## Whether anything of the night may begin with the player now: out of doors in the town, awake, free, unhunted, no fight.
func _abroad(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var law := law_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:120")
	var p := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:121")
	if law == null or p == Vector3.INF or bool(lv.get(&"_in_dungeon")) or bool(lv.get(&"on_the_road")) or law.serving(_slot(lv)) or ValleyPassage.is_running(lv):
		return false
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:123")
	if p.length() > TOWN_M or ValleyRest.fight_refusal(lv, _slot(lv)) != "" or _dp(lv) == null:
		return false
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:125")
	var pc: Variant = lv.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:126")
	var nav: TownNav = residents_of(lv).nav if residents_of(lv) != null else null
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:127")
	if (pc is PlayerController and (pc as PlayerController).interior != null) or (nav != null and nav.box_index_at(Vector2(p.x, p.z), 0.0) >= 0):
		return false                    # under a roof: nobody is asked what he does at home
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _abroad:129")
	return ((_session(lv).get(&"deeds") as ValleyDeeds).arrest_goal(_slot(lv)) as Dictionary).is_empty()


## A watchman at his work, not on the bench at the Flagon.
static func on_duty(a: ValleyResidents.Agent) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(a.person.get("role", "")) == "guard" and (bool(a.act.get("patrol", false)) or String(a.act.get("anchor", "")) == "watch_post")


## The watchman nearest the player of those who see him now (CrimeWitness: sight line, cone, the weather's and the dark's
## share, the notice die), of those on their round or at their post, and with nothing between them (a step heard through a
## wall is no man in the street): {id, key, pos} or {}.
func _seen_by_watch(lv: Node, within: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dp := _dp(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:142")
	var s := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:143")
	var p := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:144")
	var pid := (_session(lv).get(&"deeds") as ValleyDeeds).join_slot(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:145")
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:146")
	var watch := dp.observers().filter(func(o: Dictionary) -> bool:
		var a := res.agent(String(o.key))
		return a != null and on_duty(a) and not a.summoned and not res.external_hold.has(a.eid) and _flat(o.pos, p) <= within)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:149")
	var saw := CrimeWitness.witnesses(s, pid, 0, p, watch, dp._los)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:150")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:151")
	for o: Dictionary in watch:
		if int(o.id) in saw and dp._los(o.pos, p) and (best.is_empty() or _flat(o.pos, p) < _flat(best.pos, p)):
			best = o
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _seen_by_watch:154")
	return best


# ------------------------------------------------------------------ every frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:161")
	if s == null or ValleyNight.store_of(s) == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:163")
	var st := ValleyNight.state(s)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:164")
	if not is_same(st, _st):
		_loaded(lv, st)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:166")
	_tick_watch(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:167")
	_tick_affair(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:168")
	_acc += dt
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:169")
	if _acc < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:171")
	_acc = 0.0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:172")
	_tick_curfew(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:173")
	_tick_bench(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd on_valley_tick:174")
	if mode == "" and _abroad(lv) and not bool(lv.call(&"_is_any_modal_open")):
		_look_out(lv)


## Another state is there (a load, a new journey): whoever was walked goes home, what was under way is over.
func _loaded(lv: Node, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not _st.is_empty():
		_end_stop(lv, "")
		_release(lv)
		close_card()
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _loaded:184")
	_st = st
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _loaded:185")
	var af: Dictionary = st["affair"]
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _loaded:186")
	if not af.is_empty() and String(af["step"]) != "end":
		af["step"] = "end"
		af["end"] = "lost"


# ------------------------------------------------------------------ the curfew: proclaimed, told, lifted

func _tick_curfew(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_curfew:195")
	var t := now(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_curfew:196")
	var ev := ValleyNight.step_curfew(s, _store(lv).get(&"town_reasons") as Array, t)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_curfew:197")
	if not ev.is_empty():
		_post(lv, ev, t)
		ValleyFirstHour.tell(lv, String(ev.text), "proclamation", 9.0)
		last_line = String(ev.text)
		_journal(lv, ValleyNight.word("journal"), String(ev.text))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_curfew:202")
	var me := ValleyNight.slot_of(s, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_curfew:203")
	if ValleyNight.stands(s, t) and posmod(t, ValleyNight.DAY) / 60 == ValleyNight.from_hour() - 1 and int(me["bell"]) != ValleyNight.night_of(t):
		me["bell"] = ValleyNight.night_of(t)
		ValleyFirstHour.tell(lv, ValleyNight.word("reminder", {"from": ValleyNight.clock(ValleyNight.from_hour())}), "proclamation", 5.0)


## Nailed to the town's notice board, where the heralds' news hangs.
func _post(lv: Node, ev: Dictionary, t: int) -> void:
	var zzt := Time.get_ticks_usec()
	var bd: Variant = _session(lv).get(&"quest_board")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _post:211")
	if not (bd is Object) or bd == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _post:213")
	var procs: Array = (bd as Object).get(&"proclamations")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _post:214")
	procs.push_front({"quest_id": "curfew:%s:%d" % [String(ev.event), t], "kind": "town", "source": "town", "title": String(ev.title), "text": String(ev.text),
		"tick": t, "date": ValleyNight._ChronicleFormat.format_calendar_tick(t), "settlement_id": int(_session(lv).get(&"active_settlement_id")), "reason": "curfew", "stage": String(ev.event)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _post:216")
	if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


func _journal(lv: Node, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	law_of(lv)._journal(_slot(lv), title, body)


# ------------------------------------------------------------------ the watchman

func _look_out(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _look_out:228")
	var t := now(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _look_out:229")
	var me := ValleyNight.slot_of(s, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _look_out:230")
	if ValleyNight.in_hours(s, t):
		if planted_blind_watch or ValleyNight.stopped(s, _slot(lv), t):
			return
		var g := _seen_by_watch(lv, INF)
		if not g.is_empty():
			_guard = int(g.id)
			_errand.guard_key = String(g.key)
			_pursuit.player_slot = _slot(lv)
			_gone.clear()
			_dear = 1
			mode = "come"
			_t = 0.0
			last_stop = ""
			_say(lv, ValleyNight.word("hail", {"name": _name(lv, _guard)}))
			return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _look_out:245")
	var h := posmod(t, ValleyNight.DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _look_out:246")
	if int(me["word"]) != ValleyNight.night_of(t) and (h >= int(ValleyNight.cfg("curfew", "word_from_hour", 22)) or h < int(ValleyNight.cfg("curfew", "word_until_hour", 5))):
		var o := _seen_by_watch(lv, ValleyNight.num("curfew", "word_m", 7.0))
		if not o.is_empty():
			me["word"] = ValleyNight.night_of(t)
			var title := ValleyRegard.title(s, _slot(lv))
			var pool: Array = (ValleyNight.data()["words"] as Dictionary).get("word_rank" if title != "" else "word_calm", [])
			var i := int(ValleyNight.throw(s, ValleyNight.night_of(t), int(o.id), _slot(lv), "word") * float(pool.size()))
			_say(lv, VoiceWords.fill(String(pool[mini(i, pool.size() - 1)]), {"name": _name(lv, int(o.id)), "title": title}))


func _tick_watch(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if mode == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:259")
	_t += minf(dt, 0.25)                # a hitch of the machine is no head start gone
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:260")
	if not _abroad(lv):
		_end_stop(lv, "off")
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:263")
	var p := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:264")
	var r := _pursuit.tick(dt, _errand, residents_of(lv), p)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:265")
	if not bool(r.get("pursuing", false)):
		_end_stop(lv, "lost")
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:268")
	var d := float(r.get("distance", INF))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_watch:269")
	match mode:
		"come":
			if d <= ValleyNight.num("curfew", "speak_m", 2.6) and not bool(lv.call(&"_is_any_modal_open")):
				_open_stop(lv, "")
			elif d > ValleyNight.num("curfew", "lost_m", 32.0) or _t > ValleyNight.num("curfew", "come_s", 50.0):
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
	var zzt := Time.get_ticks_usec()
	return int(ValleyNight.cfg("curfew", "fine_cp", 15)) * _dear


func _open_stop(lv: Node, notice: String, again := false) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:294")
	var law := law_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:295")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:296")
	var purse := law.purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:297")
	var a := {"name": _name(lv, _guard), "from": ValleyNight.clock(ValleyNight.from_hour()), "until": ValleyNight.clock(ValleyNight.until_hour()), "fine": _fine(), "purse": purse,
		"bribe": int(ValleyNight.cfg("curfew", "bribe_cp", 9)), "last": ValleyNight.date(int((ValleyNight.state(s)["curfew"] as Dictionary).get("until", now(lv))))}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:299")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:300")
	if not _gone.has("who"):
		ch.append({"id": "who", "text": ValleyNight.word("c_who"), "enabled": true, "hint": ValleyNight.word("h_who")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:302")
	if ValleyNight.worked_today(s, slot, now(lv)):
		ch.append({"id": "work", "text": ValleyNight.word("c_work"), "enabled": true, "hint": ValleyNight.word("h_work")})
	elif not _gone.has("reason"):
		ch.append({"id": "reason", "text": ValleyNight.word("c_reason"), "enabled": true, "hint": ValleyNight.word("h_reason")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:306")
	ch.append({"id": "fine", "text": ValleyNight.word("c_fine", a), "enabled": purse >= _fine(), "hint": ValleyNight.word("h_fine" if purse >= _fine() else "h_fine_short", a)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:307")
	if not _gone.has("bribe"):
		ch.append({"id": "bribe", "text": ValleyNight.word("c_bribe", a), "enabled": purse >= int(a.bribe), "hint": ValleyNight.word("h_bribe" if purse >= int(a.bribe) else "h_fine_short", a)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:309")
	ch.append({"id": "go", "text": ValleyNight.word("c_go"), "enabled": true, "hint": ValleyNight.word("h_go", a)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:310")
	ch.append({"id": "run", "text": ValleyNight.word("c_run"), "enabled": true, "hint": ValleyNight.word("h_run")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:311")
	var spec := {"title": ValleyNight.word("title", a), "subtitle": ValleyNight.word("subtitle"), "body": ValleyNight.word("body_again" if again else "body", a),
		"facts": [{"k": ValleyNight.word("k_curfew"), "v": ValleyNight.word("v_curfew", a)}, {"k": ValleyNight.word("k_fine"), "v": VoiceWords.money(_fine())},
			{"k": ValleyNight.word("k_purse"), "v": VoiceWords.money(purse)}], "choices": ch}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:314")
	if notice != "":
		spec["notice"] = {"title": ValleyNight.word("title", a), "text": notice}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:316")
	mode = "card"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stop:317")
	_present(lv, "stop", spec)


func _answer(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _answer:322")
	var law := law_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _answer:323")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _answer:324")
	var night := ValleyNight.night_of(now(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _answer:325")
	var a := {"fine": _fine(), "bribe": int(ValleyNight.cfg("curfew", "bribe_cp", 9)), "title": ValleyRegard.title(s, slot)}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _answer:326")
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
	var zzt := Time.get_ticks_usec()
	ValleyNight.mark_stopped(_session(lv), _slot(lv), now(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _done:371")
	_end_stop(lv, how)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _done:372")
	_say(lv, line)


func _end_stop(lv: Node, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	_pursuit.release(residents_of(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_stop:377")
	_errand.guard_key = ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_stop:378")
	if mode == "card":
		close_card()
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_stop:380")
	mode = ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_stop:381")
	if how != "":
		last_stop = how


func _run(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	mode = "chase"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _run:387")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _run:388")
	_say(lv, ValleyNight.word("run_start"))


func _caught(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var law := law_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _caught:393")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _caught:394")
	_dear = int(ValleyNight.cfg("curfew", "caught_mult", 2))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _caught:395")
	var a := {"fine": _fine(), "until": ValleyNight.clock(ValleyNight.until_hour())}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _caught:396")
	if law.purse(slot) >= _fine():
		law.pay(slot, -_fine())
		_done(lv, "caught", ValleyNight.word("run_caught", a))
	else:
		_cell(lv, "caught_cell", ValleyNight.word("run_caught_cell", a))


func _got_away(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:405")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:406")
	if law_of(lv).disguised(slot):
		_done(lv, "away_hood", ValleyNight.word("run_away_hood"))
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:409")
	var fine := int(ValleyNight.cfg("curfew", "ran_fine_cp", 20))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:410")
	var sf: ValleySurfaces = s.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:411")
	sf.submit(slot, &"issue_fine", {"jurisdiction": ValleyLaw.JURISDICTION, "amount": fine, "reason": ValleyNight.word("ran_reason")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:412")
	sf.flush()
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:413")
	ValleyNight.feel(s, _guard, slot, int(ValleyNight.cfg("curfew", "ran_opinion_pm", -60)))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _got_away:414")
	_done(lv, "away", ValleyNight.word("run_away_face", {"fine": fine}))


func _cell(lv: Node, how: String, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	var left := posmod(ValleyNight.until_hour() * 60 - now(lv), ValleyNight.DAY)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _cell:419")
	_done(lv, how, "")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _cell:420")
	law_of(lv).start_sentence(_slot(lv), ceili(float(left) / 60.0), ValleyNight.word("go_reason"))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _cell:421")
	ValleyLawLife.of(lv)._place_in_cell(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _cell:422")
	_say(lv, line)


# ------------------------------------------------------------------ the affair: who walks

func affair(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyNight.state(_session(lv))["affair"]


## Where the affair's places are: work, stash (Vector3 on the ground).
func _spots(lv: Node, af: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pl := ValleyLawLife.of(lv).places(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _spots:434")
	if pl.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _spots:436")
	if String(af["kind"]) == "parcel":
		return {"work": pl.fence, "stash": pl.drop}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _spots:438")
	return {"work": _dp(lv).stall_front_at(int(af.get("stall", 0)), (pl.fence as Vector3).y), "stash": pl.fence}


const LEAP_MIN := 30
var _seen_t := 0                       # the minute the running affair was last looked after

func _tick_affair(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:446")
	if af.is_empty() or String(af["step"]) == "end":
		if not _held.is_empty():
			_release(lv)
		if _acc == 0.0:                    # (twice a second)
			_maybe_begin(lv)
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:452")
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:453")
	var a := _agent(lv, int(af["who"]))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:454")
	if res == null or a == null:
		_end_affair(lv, "lost")
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:457")
	_at += dt
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:458")
	var t := now(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:459")
	var leapt := t - _seen_t > LEAP_MIN      # a sleep, a wait, a defeat, passed in one call: this very frame knows only the clock
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:460")
	_seen_t = t
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:461")
	for id: int in _held:
		_step(res, _held[id], dt)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:463")
	var sp := _spots(lv, af)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:464")
	var p := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:465")
	var d := _flat(a.pos, p) if p != Vector3.INF else INF
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:466")
	var near := d <= ValleyNight.num("affair", "see_m", 45.0)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:467")
	if bool(lv.get(&"_in_dungeon")) or ValleyPassage.is_running(lv) or leapt or _hour_over(lv):
		_end_affair(lv, "lost")            # the player is elsewhere, or hours went by: they are home
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _tick_affair:470")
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
	var zzt := Time.get_ticks_usec()
	var h := posmod(now(lv), ValleyNight.DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _hour_over:527")
	return h >= int(ValleyNight.cfg("affair", "until_hour", 4)) + 2 and h < 20


func _to(_lv: Node, af: Dictionary, step: String) -> void:
	var zzt := Time.get_ticks_usec()
	af["step"] = step
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _to:532")
	_at = 0.0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _to:533")
	_near_s = 0.0


func _maybe_begin(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:538")
	var t := now(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:539")
	var h := posmod(t, ValleyNight.DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:540")
	if mode != "" or not (h >= int(ValleyNight.cfg("affair", "from_hour", 22)) or h < int(ValleyNight.cfg("affair", "until_hour", 4))) or not _abroad(lv) \
			or bool(lv.call(&"_is_any_modal_open")) or not ValleyNight.affair_tonight(s, t):
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:543")
	var dp := _dp(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:544")
	var p := _pos(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:545")
	var pl := ValleyLawLife.of(lv).places(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:546")
	if pl.is_empty() or minf(_flat(dp.stall_front_at(0, p.y), p), _flat(pl.fence, p)) > ValleyNight.num("affair", "near_m", 60.0):
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:548")
	var pool := _at_home(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:549")
	var who := ValleyNight.who_goes(s, pool, t)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:550")
	if who == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:552")
	var night := ValleyNight.night_of(t)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:553")
	var kind := "theft" if ValleyNight.throw(s, night, 0, 0, "kind") < 0.65 else "parcel"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:554")
	var victim := _keeper_for(lv, who, night) if kind == "theft" else 0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:555")
	if victim == 0:
		kind = "parcel"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _maybe_begin:557")
	begin(lv, kind, who, victim)


## The night's affair begins: `who` leaves their door.
func begin(lv: Node, kind: String, who: int, victim: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:563")
	var af := ValleyNight.open_affair(s, kind, who, victim, now(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:564")
	var a := _agent(lv, who)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:565")
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:566")
	if kind == "theft":
		var n := maxi(1, res.places.anchor_count("market", "stall_front"))
		af["stall"] = posmod(victim + int(af["night"]), n)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:569")
	a.pos = res.places.ground(res.places.home(String(a.person.get("home", "")))["door"] as Vector2)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:570")
	_send(lv, who, _spots(lv, af)["work"], ValleyNight.num("affair", "walk_mps", 1.6))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:571")
	_to(lv, af, "go")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:572")
	_seen_t = now(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd begin:573")
	return af


## Who is in bed at home and could get up: grown, of the town's own people, no kin, sweetheart or companion of the player.
func _at_home(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _at_home:579")
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _at_home:580")
	var s := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _at_home:581")
	var law := law_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _at_home:582")
	var pid := (_session(lv).get(&"deeds") as ValleyDeeds).join_slot(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _at_home:583")
	for a: ValleyResidents.Agent in res.agents:
		if a.phase != ValleyResidents.PH_INDOORS or a.summoned or a.age == "child" or res.external_hold.has(a.eid) or res.table.absent.has(a.key):
			continue
		var id := int(s.person_by_key(StringName(a.key)))
		if id == 0 or ValleyFriends.on_road(s, id) or not law.sentence_of(id).is_empty() or ((int(s.bonds(id, pid)) | int(s.bonds(pid, id))) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER | E.B_COMPANION)) != 0:
			continue
		out.append(id)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _at_home:590")
	return out


func _keeper_for(lv: Node, thief: int, night: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _store(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _keeper_for:595")
	var best := 0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _keeper_for:596")
	var bs := -1.0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _keeper_for:597")
	for id: int in s.persons:
		if id == thief or s.is_visitor(id) or not String((s.extra.get(id, {}) as Dictionary).get("job", "")) in ["merchant", "weaver", "broker", "caravaner"] or (int(s.persons[id].flags) & E.P_ALIVE) == 0 \
				or int(s.persons[id].wealth) / E.FX_ONE < 12:
			continue
		var r := ValleyNight.throw(_session(lv), night, id, 0, "victim")
		if r > bs:
			bs = r
			best = id
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _keeper_for:605")
	return best


# ---- walking them

func _take(lv: Node, person: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _held.has(person):
		return _held[person]
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:613")
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:614")
	var a := _agent(lv, person)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:615")
	if a == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:617")
	res.places.release_seat(a.key)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:618")
	res._slot_release(a)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:619")
	res.external_hold[a.eid] = true
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:620")
	a.seat_id = ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:621")
	a.summoned = true
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:622")
	a.seated = false
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:623")
	a.act = {}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:624")
	a.pose_kind = &""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:625")
	a.prop = &"spear" if String(a.person.get("role", "")) == "guard" else &""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:626")
	a.prop_l = &""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:627")
	a.glide_to = Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:628")
	a.phase = ValleyResidents.PH_WALK
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:629")
	_held[person] = {"a": a, "walk": PathWalk.new(), "pace": 1.5, "done": true}
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take:630")
	return _held[person]


func _send(lv: Node, person: int, to: Vector3, pace: float) -> void:
	var zzt := Time.get_ticks_usec()
	var h := _take(lv, person)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:635")
	if h.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:637")
	var a := h["a"] as ValleyResidents.Agent
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:638")
	var here := Vector2(a.pos.x, a.pos.z)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:639")
	var goal := Vector2(to.x, to.z)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:640")
	var nav: TownNav = residents_of(lv).nav
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:641")
	var path := nav.find_path(here, goal) if nav != null else PackedVector2Array([goal])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:642")
	(h["walk"] as PathWalk).start(path if not path.is_empty() else PackedVector2Array([goal]), here)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:643")
	h["pace"] = pace
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:644")
	h["done"] = false
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _send:645")
	a.phase = ValleyResidents.PH_WALK


func _step(res: ValleyResidents, h: Dictionary, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := h["a"] as ValleyResidents.Agent
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:650")
	if bool(h["done"]) or bool(h.get("still", false)):
		a.speed_now = 0.0
		if a.pose_kind != &"":
			a.phase = ValleyResidents.PH_AT        # at something, not under way: the pose is worn
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:655")
	var w: PathWalk = h["walk"]
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:656")
	var on := w.step(dt, float(h["pace"]))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:657")
	a.phase = ValleyResidents.PH_WALK
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:658")
	a.pos = res.places.ground(w.pos)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:659")
	a.speed_now = w.speed if on else 0.0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:660")
	if w.dir != Vector2.ZERO:
		a.yaw = PathWalk.turn(a.yaw, atan2(w.dir.x, w.dir.y), dt)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _step:662")
	h["done"] = not on


func _arrived(af: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not _held.has(int(af["who"])) or bool((_held[int(af["who"])] as Dictionary)["done"])


static func _face(a: ValleyResidents.Agent, at: Vector3, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if at != Vector3.INF and _flat(at, a.pos) > 0.2:
		a.yaw = PathWalk.turn(a.yaw, atan2(at.x - a.pos.x, at.z - a.pos.z), dt)


func _still(lv: Node, person: int, on: bool) -> void:
	var zzt := Time.get_ticks_usec()
	if _held.has(person):
		_held[person]["still"] = on
	elif on:
		_take(lv, person)


func _go_home(lv: Node, af: Dictionary, pace: float) -> void:
	var zzt := Time.get_ticks_usec()
	var a := _agent(lv, int(af["who"]))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _go_home:683")
	var door: Vector2 = residents_of(lv).places.home(String(a.person.get("home", "")))["door"]
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _go_home:684")
	_still(lv, int(af["who"]), false)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _go_home:685")
	_send(lv, int(af["who"]), Vector3(door.x, a.pos.y, door.y), pace)


func _flee(lv: Node, af: Dictionary, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	_go_home(lv, af, ValleyNight.num("affair", "flee_mps", 4.2))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _flee:690")
	_to(lv, af, "flee")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _flee:691")
	af["end"] = "fled"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _flee:692")
	_say(lv, line)


func _end_affair(lv: Node, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_affair:697")
	af["step"] = "end"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_affair:698")
	af["end"] = how
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_affair:699")
	if _card_kind == "affair":
		close_card()
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _end_affair:701")
	_release(lv)


## Back to their own day, from where they stand.
static func _free(res: ValleyResidents, a: ValleyResidents.Agent) -> void:
	var zzt := Time.get_ticks_usec()
	a.summoned = false
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _free:707")
	a.speed_now = 0.0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _free:708")
	a.pose_kind = &""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _free:709")
	a.zone = ""                        # the schedule plans them again on its next pass
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _free:710")
	a.activity = ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _free:711")
	res.external_hold.erase(a.eid)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _free:712")
	if not res._torn_down:
		a.phase = ValleyResidents.PH_WALK
		res._route(a, Vector2(a.pos.x, a.pos.z))


func _release(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _release:719")
	for id: int in _held:
		if res != null:
			_free(res, (_held[id] as Dictionary)["a"] as ValleyResidents.Agent)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _release:722")
	_held.clear()


# ------------------------------------------------------------------ the affair: what the player does

## The slot saw them: he can tell of it for `report_days`. `how` "word", or "shown" when he knows where it went.
func _sees(lv: Node, af: Dictionary, how: String) -> void:
	var zzt := Time.get_ticks_usec()
	ValleyNight.slot_of(_session(lv), _slot(lv))["knows"] = {"who": int(af["who"]), "victim": int(af["victim"]), "kind": String(af["kind"]), "how": how,
		"until": now(lv) + int(ValleyNight.cfg("affair", "report_days", 2)) * ValleyNight.DAY}


func knows(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var k: Dictionary = ValleyNight.slot_of(_session(lv), _slot(lv))["knows"]
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd knows:735")
	return k if not k.is_empty() and now(lv) < int(k["until"]) else {}


func _forget(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	ValleyNight.slot_of(_session(lv), _slot(lv))["knows"] = {}


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd interact_candidates:744")
	if _session(lv) == null or mode != "":
		return out
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd interact_candidates:746")
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd interact_candidates:747")
	if af.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd interact_candidates:749")
	if String(af["step"]) in ["work", "carry", "hide", "flee"]:
		var a := _agent(lv, int(af["who"]))
		if a != null and _held.has(int(af["who"])) and _flat(a.pos, pos) <= ValleyNight.num("affair", "reach_m", 3.0) + 1.0:
			out.append({"id": "night:who", "pos": a.pos, "reach": ValleyNight.num("affair", "reach_m", 3.0), "fixed": false, "bias_deg": InteractPick.PRIORITY_DEG, "what": "p_" + String(af["kind"])})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd interact_candidates:753")
	if bool(af["hidden"]) and String(knows(lv).get("how", "")) == "shown" and now(lv) < (int(af["night"]) + 1) * ValleyNight.DAY + ValleyNight.DAY / 2:
		var sp := _spots(lv, af)
		if not sp.is_empty() and _flat(sp["stash"], pos) <= STASH_REACH_M + 1.0:
			out.append({"id": "night:stash", "pos": Vector3((sp["stash"] as Vector3).x, pos.y, (sp["stash"] as Vector3).z), "reach": STASH_REACH_M, "fixed": true,
				"bias_deg": InteractPick.PRIORITY_DEG, "what": "p_stash_" + String(af["kind"])})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd interact_candidates:758")
	return out


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] " + ValleyNight.word(String(t.get("what", "")))


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if String(t.get("id", "")) == "night:stash":
		_open_stash(lv)
	else:
		_open_affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd use_interact_target:770")
	return true


func _words(lv: Node, af: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"name": _name(lv, int(af["who"])), "victim": _name(lv, int(af["victim"])), "coin": int(af["coin"]), "share": _share(af)}


static func _share(af: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return int(af["coin"]) * int(ValleyNight.cfg("affair", "share_bp", 3333)) / 10000


func _guard_near(lv: Node, at: Vector3, who: int) -> int:
	var zzt := Time.get_ticks_usec()
	var law := law_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _guard_near:783")
	var res := residents_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _guard_near:784")
	var free := _dp(lv).observers().filter(func(o: Dictionary) -> bool:
		var a := res.agent(String(o.key))
		return a != null and not a.summoned and not res.external_hold.has(a.eid))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _guard_near:787")
	var key := law._nearest_guard(free, at, who, ValleyNight.num("affair", "guard_call_m", 70.0))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _guard_near:788")
	return int(_store(lv).person_by_key(StringName(key))) if key != "" else 0


func _open_affair(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:793")
	var kind := String(af["kind"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:794")
	var w := _words(lv, af)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:795")
	var before := kind == "theft" and int(af["ev"]) == 0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:796")
	if not af.has("from_step"):
		af["from_step"] = String(af["step"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:798")
	_still(lv, int(af["who"]), true)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:799")
	_agent(lv, int(af["who"])).pose_kind = &""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:800")
	_sees(lv, af, "word")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:801")
	_to(lv, af, "stand")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:802")
	var g := _guard_near(lv, _agent(lv, int(af["who"])).pos, int(af["who"]))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:803")
	w["guard"] = _name(lv, g)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:804")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:805")
	if not af.has("asked"):
		ch.append({"id": "stop", "text": ValleyNight.word("c_stop_" + kind), "enabled": true, "hint": ValleyNight.word("h_stop")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:807")
	ch.append({"id": "watch", "text": ValleyNight.word("c_watch"), "enabled": true, "hint": ValleyNight.word("h_watch" if g != 0 else "h_watch_far", w)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:808")
	ch.append({"id": "follow", "text": ValleyNight.word("c_follow"), "enabled": true, "hint": ValleyNight.word("h_follow")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:809")
	ch.append({"id": "away", "text": ValleyNight.word("c_away"), "enabled": true, "hint": ValleyNight.word("h_away")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:810")
	if int(w.share) > 0:
		ch.append({"id": "share", "text": ValleyNight.word("c_share", w), "enabled": true, "hint": ValleyNight.word("h_share")})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_affair:812")
	_present(lv, "affair", {"title": ValleyNight.word("t_" + kind, w), "subtitle": ValleyNight.word("s_" + kind, w),
		"body": ValleyNight.word("b_" + kind + ("_before" if before else ""), w), "facts": [], "choices": ch})


func _choose(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:818")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:819")
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:820")
	var kind := String(af["kind"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:821")
	var who := int(af["who"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:822")
	var w := _words(lv, af)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:823")
	if String(af["step"]) != "stand":
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _choose:825")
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
	var zzt := Time.get_ticks_usec()
	_go_home(lv, af, ValleyNight.num("affair", "sneak_mps", 1.9))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _settled:880")
	_to(lv, af, "home")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _settled:881")
	af["end"] = how
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _settled:882")
	_say(lv, line)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _settled:883")
	_journal(lv, ValleyNight.word("journal_title"), line)


## The watchman has them by the arm: told, held for the bench, led off.
func _take_in(lv: Node, af: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:889")
	var who := int(af["who"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:890")
	var w := _words(lv, af)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:891")
	w["guard"] = _name(lv, _caller)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:892")
	var r := ValleyNight.report(s, ValleyCourt.of(lv), _slot(lv), af, "caught")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:893")
	if String(af["kind"]) == "parcel":
		af["goods"] = 0                             # the watch has the wares
		ValleyNight.syndicate(s, _slot(lv), -int(ValleyNight.cfg("affair", "parcel_standing", 5)), ValleyNight.num("affair", "parcel_heat", 0.05))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:896")
	_forget(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:897")
	af["end"] = "caught"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:898")
	_still(lv, who, false)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:899")
	var door: Vector3 = ValleyLawLife.of(lv).places(lv)["cell_door"]
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:900")
	_send(lv, who, door, ValleyNight.num("affair", "lead_mps", 1.5))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:901")
	_send(lv, _caller, door, ValleyNight.num("affair", "lead_mps", 1.5))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:902")
	_to(lv, af, "led")
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:903")
	var line := ValleyNight.word("taken", w)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:904")
	if bool(r.get("ok", false)):
		w["hour"] = ValleyNight.when(int(r.until))
		line += " " + ValleyNight.word("held_bench" if bool(r.bench) else "held_town", w)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:907")
	_say(lv, line)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _take_in:908")
	_journal(lv, ValleyNight.word("journal_title"), line)


# ---- what was hidden

func _open_stash(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:915")
	var kind := String(af["kind"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:916")
	var w := _words(lv, af)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:917")
	var ch: Array = []
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:918")
	if kind == "theft":
		ch.append({"id": "return", "text": ValleyNight.word("c_return", w), "enabled": true, "hint": ValleyNight.word("h_return", w)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:920")
	ch.append({"id": "keep", "text": ValleyNight.word("c_keep"), "enabled": true, "hint": ValleyNight.word("h_keep_" + kind, w)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:921")
	ch.append({"id": "leave", "text": ValleyNight.word("c_leave"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _open_stash:922")
	_present(lv, "stash", {"title": ValleyNight.word("t_stash_" + kind), "subtitle": "", "body": ValleyNight.word("b_stash_" + kind, w), "facts": [], "choices": ch})


func _stash(lv: Node, id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:927")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:928")
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:929")
	var who := int(af["who"])
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:930")
	var w := _words(lv, af)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:931")
	if not id in ["return", "keep"] or not bool(af["hidden"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:933")
	af["hidden"] = false
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:934")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:935")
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
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:946")
	af["coin"] = 0
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:947")
	_say(lv, line)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _stash:948")
	_journal(lv, ValleyNight.word("journal_title"), line)


# ------------------------------------------------------------------ told at the assize; the bench in the morning

## The assize card's row for a player who saw something in the night (ValleyLawLife.open_court).
func court_choices(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var k := knows(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd court_choices:956")
	if k.is_empty() or not law_of(lv).sentence_of(int(k["who"])).is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd court_choices:958")
	return [{"id": "report_night", "text": ValleyNight.word("c_report", {"name": _name(lv, int(k["who"]))}), "enabled": true, "hint": ValleyNight.word("h_report")}]


func report_at_court(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var k := knows(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:963")
	var af := affair(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:964")
	if k.is_empty() or af.is_empty() or int(af["who"]) != int(k["who"]):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:966")
	var r := ValleyNight.report(_session(lv), ValleyCourt.of(lv), _slot(lv), af, String(k["how"]))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:967")
	_forget(lv)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:968")
	if not bool(r.get("ok", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:970")
	var line := ValleyNight.word("reported_bench" if bool(r.bench) else "reported", {"name": _name(lv, int(af["who"])), "charge": String(r.charge)})
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:971")
	_journal(lv, ValleyNight.word("journal_title"), line)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:972")
	_say(lv, line)
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd report_at_court:973")
	return line


## The bench has judged somebody he told of (ValleyNight.on_verdict): what became of it is said to him.
func _tick_bench(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	for line: String in ValleyNight.take_news(_session(lv), _slot(lv)):
		_say(lv, line)
		_journal(lv, ValleyNight.word("journal_title"), line)


# ------------------------------------------------------------------ the card

func _present(lv: Node, kind: String, spec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "NightCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(_on_dismissed.bind(weakref(lv)))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _present:992")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _present:993")
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _present:994")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _present:995")
	spec["realm_material"] = "forge_iron"
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _present:996")
	_card.present(spec)


func card_kind() -> String:
	var zzt := Time.get_ticks_usec()
	return _card_kind if _card != null and is_instance_valid(_card) and _card.is_open() else ""


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	_card_kind = ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd close_card:1005")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_choice:1011")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_choice:1013")
	var kind := _card_kind
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_choice:1014")
	close_card()
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_choice:1015")
	match kind:
		"stop":
			_answer(lv, id)
		"affair":
			_choose(lv, id)
		"stash":
			_stash(lv, id)


## Put away without an answer: the watchman asks again, the one at the shutters takes it for a yes.
func _on_dismissed(lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_dismissed:1027")
	var kind := _card_kind
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_dismissed:1028")
	_card_kind = ""
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_dismissed:1029")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_night_life.gd _on_dismissed:1031")
	if kind == "stop":
		_answer(lv, "")
	elif kind == "affair":
		_choose(lv, "follow")
