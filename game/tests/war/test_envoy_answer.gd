extends SceneTree
## Cloud MQ: the man who carries the answer (EnvoyAnswer, ValleyEnvoyAnswer). The worlds are test_envoy_bearer's own: an envoy comes to the
## court of the ruler the player serves by the Chronicle alone, and the journey is saved there. First the rules on that session, then the
## walked valley with the same save opened by F9's own call. Each demand has its planted fault, set in the same run: it must then be missed.
##   EA1  an envoy waits, nobody has asked yet; the hall asks: not in the first evening, not in the first ten minutes, not one who wears the crown
##        planted: planted_early
##   EA2  taken on: the journal has who, why, until when, what comes of staying away, as a town's matter; refused, he may still think better of it
##   EA3  each of the four ways reaches the Chronicle as that way; the journal tells it. planted: planted_deaf, all say it as it was given
##   EA4  the purse is short: the row is shut and says why, nothing is taken and the envoy waits; with the sum it leaves once. planted: planted_blind
##   EA5  a war that comes of it makes it a realm's matter, in the words of that end
##   EA6  nobody goes: after his last day the matter is closed with what was done instead. planted: planted_forever
##   EA7  saved and loaded in the middle: the same envoy, the same answer, the same end; a save without it loads. planted: planted_unsaved
##   EA8  a month later one sentence, by the wars of that day, and once. planted: planted_again
##   EA9  every sentence is there for every end, filled in, in both themes; what is said in passing fits a caption
##   EA10 in the walked town: he stands at the Flagon by day and not by night, on open ground, and is spoken to before there is an answer
##   EA11 whoever keeps the hall's count says it all in his own talk, and a row takes it on; the goal line, the mark and the pin are at the envoy
##   EA12 by the key and the card's own button it is said; he answers, he is gone, the mark fades
##   EA13 the next day somebody names it in passing, a month on somebody he talks to has the sentence, once
##   godot --headless --path game --script res://tests/war/test_envoy_answer.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Goal := preload("res://quests/quest_goal.gd")
const DAYS := 130
const WORLDS := [["old_empire", 2], ["free_cities", 2], ["shattered_provinces", 3], ["free_cities", 6]]

var u: RefCounted
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _boot(preset: String, seed_v: int, year: int) -> ValleySession:
	var s := ValleySession.new()
	var b := s.boot({"preset": preset, "seed": seed_v, "jump_in_year": year, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	return s if bool(b.get("ok", false)) else null


func _load(path: String) -> ValleySession:
	var s := _boot("old_empire", 1, 0)
	return s if s != null and bool(s.load_valley(path).get("ok", false)) else null


func _go() -> void:
	u = U.new("envoy_answer")
	var no: Array[String] = []                       # the journeys whose ruler says no
	var yes: Array[String] = []
	for w: Array in WORLDS:
		var s := _boot(w[0], w[1], 2)
		if not u.check(s != null, "boot %s %d" % w):
			continue
		for _d in DAYS:
			s.chronicle.call(&"advance_days", 1)
			var k := EnvoyBearer.waiting(s, 0)
			if k.is_empty() or int(k["until"]) - _tick(s) < 3 * 1440:
				continue
			s.chronicle.call(&"run_to_tick", _tick(s) + 600)            # ten in the morning: the envoy stands outside
			var path := OS.get_user_data_dir().path_join("envoy_answer_%s_%d.rlmsav" % w)
			if bool(s.save_valley(path).get("ok", false)):
				(yes if bool(k["pays"]) else no).append(path)
				print("  the world: %s %d, day %d, %s, %s asks %d coppers, until %d" % [w[0], w[1], _tick(s) / 1440, "yes" if bool(k["pays"]) else "no", k["realm_name"], int(k["price_cp"]), int(k["until"])])
			break
	if u.check(not no.is_empty(), "EA0 an envoy waits for a no in %d worlds and for a yes in %d" % [no.size(), yes.size()]):
		_asking(no[0])
		_ways(no)
		for p: String in yes.slice(0, 1):
			_yes(p)
		_short(no[0])
		_late(no)
		_saved(no[0])
		_month(no[0])
	_words()
	if not no.is_empty():
		await _walked(no)
	quit(u.finish())


static func _tick(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


static func _quest(s: ValleySession) -> Dictionary:
	for e: Dictionary in s.quest_log.get_entries(0):
		if String(e["quest_id"]).begins_with(EnvoyAnswer.QUEST):
			return e
	return {}


## A loaded journey in which the envoy has been noticed.
func _at(path: String) -> ValleySession:
	var s := _load(path)
	if s != null:
		EnvoyAnswer.of(s).look(s, 0)
	return s


# ------------------------------------------------------------------ the rules

func _asking(path: String) -> void:
	var s := _at(path)
	var e := EnvoyAnswer.of(s)
	u.check(String(e.now_of(0).get("state", "")) == "waits" and e.may_ask(s, 0), "EA1 he waits, nobody has asked yet, and the hall may ask", e.now_of(0))
	var l := OrientationLine.of(s)
	l.offer(0, "blade")
	var held := not e.may_ask(s, 0) and OrientationLine.holds(s, 0)
	EnvoyAnswer.planted_early = true
	var missed := e.may_ask(s, 0)
	EnvoyAnswer.planted_early = false
	u.check(held and missed, "EA1 not while the first evening holds (planted: he is asked)", [held, missed])
	l._slots[0]["status"] = OrientationLine.ST_WAITING            # he goes his own way: the first ten minutes are still his
	var soon := e.may_ask(s, 0)
	l._slots[0]["offered_tick"] = _tick(s) - 11
	u.check(not OrientationLine.holds(s, 0) and not soon and e.may_ask(s, 0), "EA1 not in the first ten minutes, and then he is asked", [soon])
	var me := s.directive_desk().person_of(0)
	var rules := Crowned.new(s)
	u.check(me != 0 and not e.may_ask(rules, 0), "EA1 not one who wears the crown himself")

	e.refuse(0)
	var no_quest := _quest(s).is_empty() and not e.may_ask(s, 0) and e.may_think_better(s, 0)
	u.check(no_quest and e.take(s, 0, "Rowan Ash"), "EA2 refused, nothing is in the journal and nobody asks again; he may think better of it")
	var q := _quest(s)
	var t: Dictionary = s.quest_log.tasks(0)[0]
	print("  the journal: ", q.get("notes", []))
	u.check(String(q.get("status", "")) == "active" and String(t["aim"]).contains("no") and t["who"] == "Rowan Ash" and String(t["why"]).contains("remembered") and int(t["scale"]) == PlayerQuestLog.SCALE_TOWN
		and int(t["due"]) == EnvoyAnswer.last_day(e.now_of(0)) and int(t["due"]) * 1440 < int(e.now_of(0)["until"]) and String(t["if_late"]) != "" and bool(t["tracked"]), "EA2 taken on: what, who, why, how large, by when and what then", t)


## A session whose slot wears a crown, as EnvoyAnswer asks for it.
class Crowned extends RefCounted:
	class Desk extends DirectiveDesk:
		func is_ruler(_slot: int) -> bool:
			return true
	var chronicle: Object
	var quest_board: Object
	var _desk: Desk

	func _init(s: ValleySession) -> void:
		chronicle = s.chronicle
		quest_board = s.quest_board
		_desk = Desk.new(s)

	func directive_desk() -> DirectiveDesk:
		return _desk


## What the Chronicle has written of the answer: the kind of the order it was brought by, 0 for none.
static func _borne(s: ValleySession, since: int) -> int:
	for ev: Dictionary in s.chronicle.call(&"events_since", since, 0.0, false):
		if String(DirectiveDesk._event_kind_name(int(ev.get("kind", 0)))) == "PolicyEnacted" and int(ev.get("subkind", 0)) in [19, 20]:
			return int(ev.get("payload1", 0)) if int(ev["subkind"]) == 20 else int(ev.get("payload0", 0))
	return 0


func _say(path: String, way: String) -> Dictionary:
	var s := _at(path)
	var e := EnvoyAnswer.of(s)
	e.take(s, 0, "Rowan Ash")
	s.surfaces.credit_coin(0, 9000)
	s.purse.adopt(0)
	var n := int(s.chronicle.call(&"event_count"))
	var c0 := s.surfaces.coin_of(0)
	var r := e.give(s, 0, way)
	return {"s": s, "r": r, "borne": _borne(s, n), "left": c0 - s.surfaces.coin_of(0), "q": _quest(s)}


func _ways(saves: Array[String]) -> void:
	var wars := 0
	var grown := 0
	var bad: Array = []
	for path: String in saves:
		for way: String in EnvoyBearer.WAYS:
			var x := _say(path, way)
			var want := int(DirectiveDesk.ENVOY_KINDS[way])
			var q: Dictionary = x["q"]
			var ok: bool = bool(x["r"]["ok"]) and String(x["r"]["way"]) == way and int(x["borne"]) == want and String(q["status"]) == "completed" and String(q["outcome_note"]) != "" and String(x["r"]["text"]).length() > 40
			if not ok:
				bad.append([path.get_file(), way, x["r"], x["borne"], want, q.get("status", "")])
			if bool(x["r"]["war"]):
				wars += 1
				grown += int(int(q["task"]["scale"]) == PlayerQuestLog.SCALE_REALM and String(q["task"]["why"]).contains("war") and String(q["outcome_note"]).contains("war") and String(x["r"]["text"]).contains("declaration of war"))
			if path == saves[0] or bool(x["r"]["war"]):
				print("  %s%s: %s\n     journal: %s" % [way, " (war)" if bool(x["r"]["war"]) else "", x["r"]["text"], q["outcome_note"]])
	u.check(bad.is_empty(), "EA3 each of the four ways reaches the Chronicle as itself, in %d worlds" % saves.size(), bad)
	EnvoyAnswer.planted_deaf = true
	var deaf := _say(saves[0], EnvoyBearer.RUDER)
	EnvoyAnswer.planted_deaf = false
	u.check(int(deaf["borne"]) == int(DirectiveDesk.ENVOY_KINDS[EnvoyBearer.AS_IS]), "EA3 planted: a ruder word arrives as it was given, and is caught", deaf["borne"])
	u.check(wars > 0 and grown == wars, "EA5 the war that comes of it makes it a realm's matter, and everybody says so", [wars, grown])


func _yes(path: String) -> void:
	for way: String in [EnvoyBearer.AS_IS, EnvoyBearer.KINDER, EnvoyBearer.RUDER]:
		var x := _say(path, way)
		print("  yes, %s: %s\n     journal: %s" % [way, x["r"]["text"], x["q"]["outcome_note"]])
		u.check(bool(x["r"]["ok"]) and not bool(x["r"]["war"]) and int(x["left"]) == 0 and String(x["q"]["outcome_note"]).contains("yes"), "EA3 a yes, %s: the hall pays and there is no war" % way, x["r"])


func _short(path: String) -> void:
	var s := _at(path)
	var e := EnvoyAnswer.of(s)
	e.take(s, 0, "Rowan Ash")
	s.surfaces.credit_coin(0, 7 - s.surfaces.coin_of(0))
	s.purse.adopt(0)
	var host := Host.new()
	host.session = s
	var paid := func() -> Dictionary: return (ValleyEnvoyAnswer.ways(host, e.now_of(0)) as Array).back()
	var row: Dictionary = paid.call()
	ValleyEnvoyAnswer.planted_blind = true
	var blind: Dictionary = paid.call()
	ValleyEnvoyAnswer.planted_blind = false
	var r := e.give(s, 0, EnvoyBearer.PAID)
	u.check(row["id"] == EnvoyBearer.PAID and not bool(row["enabled"]) and String(row["hint"]).contains("7 coppers") and bool(blind["enabled"]), "EA4 the purse is short: the row is shut and says why (planted: it is open)", row)
	u.check(not bool(r["ok"]) and r["error"] == "purse" and s.surfaces.coin_of(0) == 7 and String(e.now_of(0)["state"]) == "told" and String(_quest(s)["status"]) == "active", "EA4 and nothing is taken, the envoy still waits", r)
	var x := _say(path, EnvoyBearer.PAID)
	u.check(int(x["left"]) == int((EnvoyAnswer.of(x["s"]).slot(0)["after"][0] as Dictionary)["price_cp"]) and not bool(x["r"]["war"]), "EA4 with the sum it leaves the purse, once", x["left"])
	host.free()


class Host extends Node:
	var session: Object
	var local_slot := 0


## On to the day after the envoy has ridden.
static func _past_him(s: ValleySession) -> void:
	s.chronicle.call(&"run_to_tick", int(EnvoyAnswer.of(s).now_of(0)["until"]) + 120)


func _late(saves: Array[String]) -> void:
	for path: String in saves:
		var s := _at(path)
		var e := EnvoyAnswer.of(s)
		e.take(s, 0, "Rowan Ash")
		_past_him(s)
		EnvoyAnswer.planted_forever = true
		e.look(s, 0)
		var forever := String(_quest(s)["status"]) == "active"
		EnvoyAnswer.planted_forever = false
		e.look(s, 0)
		var q := _quest(s)
		print("  nobody went: ", q["outcome_note"])
		u.check(forever and String(q["status"]) == "failed" and String(q["outcome_note"]).contains("letter") and e.now_of(0).is_empty() and String((e.slot(0)["after"][0] as Dictionary)["way"]) == EnvoyAnswer.LATE,
			"EA6 his last day goes by: the journal says what was done instead (planted: it stands open)", [forever, q["status"]])
	var s2 := _at(saves[0])
	_past_him(s2)
	EnvoyAnswer.of(s2).look(s2, 0)
	u.check(_quest(s2).is_empty() and EnvoyAnswer.of(s2).now_of(0).is_empty() and (EnvoyAnswer.of(s2).slot(0)["after"] as Array).is_empty(), "EA6 who never took it on hears nothing of it")


## The same entries of the same types; an entry one of them has not written yet is at its default in the other.
static func _same(a: Dictionary, b: Dictionary) -> bool:
	for k: Variant in a.merged(b):
		var x: Variant = a.get(k, b.get(k))
		var y: Variant = b.get(k, a.get(k))
		if typeof(x) != typeof(y) or x != y or (not (a.has(k) and b.has(k)) and x):
			return false
	return true


func _saved(path: String) -> void:
	var s := _at(path)
	var e := EnvoyAnswer.of(s)
	u.check(e.to_dict(1).is_empty(), "EA7 nothing is written for a slot without a matter")
	e.take(s, 0, "Rowan Ash")
	var mid := OS.get_user_data_dir().path_join("envoy_answer_mid.rlmsav")
	s.save_valley(mid)
	var back := _load(mid)
	var b := EnvoyAnswer.of(back)
	var same := _same(b.now_of(0), e.now_of(0)) and String(_quest(back)["status"]) == "active"
	back.surfaces.credit_coin(0, 9000)
	back.purse.adopt(0)
	s.surfaces.credit_coin(0, 9000)
	s.purse.adopt(0)
	b.look(back, 0)
	var r1 := e.give(s, 0, EnvoyBearer.RUDER)
	var r2 := b.give(back, 0, EnvoyBearer.RUDER)
	u.check(same and _same(r1, r2) and _same(e.slot(0)["after"][0], b.slot(0)["after"][0]), "EA7 saved in the middle and loaded: the same envoy, the same answer, the same end", [same, r1, r2])
	back.save_valley(mid)
	var after := _load(mid)
	u.check(_same(EnvoyAnswer.of(after).slot(0)["after"][0], b.slot(0)["after"][0]), "EA7 what came of it is kept, too")
	EnvoyAnswer.planted_unsaved = true
	back.save_valley(mid)
	EnvoyAnswer.planted_unsaved = false
	var lost := _load(mid)
	u.check(lost != null and (EnvoyAnswer.of(lost).slot(0)["after"] as Array).is_empty(), "EA7 a save without it loads and has none of it (planted: it is not written)")


func _month(path: String) -> void:
	var s := _at(path)
	var e := EnvoyAnswer.of(s)
	e.take(s, 0, "Rowan Ash")
	s.surfaces.credit_coin(0, 9000)
	s.purse.adopt(0)
	e.give(s, 0, EnvoyBearer.PAID)
	var quiet := e.word_of(s, 0).is_empty()
	s.chronicle.call(&"advance_days", 1)
	var w := e.word_of(s, 0)
	u.check(quiet and String(w.get("part", "")) == "said", "EA8 nothing is said the same day; the next day it is named", w.get("text", ""))
	EnvoyAnswer.heard(w)
	u.check(e.word_of(s, 0).is_empty(), "EA8 and once")
	s.chronicle.call(&"advance_days", 30)
	w = e.word_of(s, 0)
	print("  the month: ", w.get("text", ""))
	EnvoyAnswer.planted_again = true
	EnvoyAnswer.heard(w)
	e.look(s, 0)
	var again := not e.word_of(s, 0).is_empty()
	EnvoyAnswer.planted_again = false
	EnvoyAnswer.heard(e.word_of(s, 0))
	var once := e.word_of(s, 0).is_empty()
	e.look(s, 0)
	u.check(String(w.get("part", "")) == "month" and again and once and (e.slot(0)["after"] as Array).is_empty(), "EA8 a month later one sentence, once, and then it is over (planted: again and again)", [again, once])
	# The sentence goes by the wars of that day, whatever came of it at once.
	var m := {"key": "%d|1" % EnvoyAnswer._realm((w["row"] as Dictionary)), "pays": false, "way": EnvoyBearer.AS_IS, "war": true}
	var at_war := EnvoyBearer.at_war(s, 0, EnvoyAnswer._realm(m))
	u.check(EnvoyAnswer._turned_out(s, 0, m) == ("war" if at_war else "war_over") and EnvoyAnswer._turned_out(s, 0, m.merged({"war": false}, true)) == ("war_other" if at_war else "no"), "EA8 war, or a war that is over, or none: as it stands that day", at_war)


func _words() -> void:
	var bad: Array = []
	var was := ThemeData.active_id()
	for theme: String in [ThemeData.DEFAULT_ID, "prehistoric"]:
		ThemeData.set_active(theme)
		var w: Dictionary = EnvoyAnswer.doc()["words"]
		if theme != ThemeData.DEFAULT_ID and not String(w["card.title"]).contains("speaker"):
			bad.append([theme, "its own words are not read"])
		var need: Array[String] = ["ask.what", "ask.when", "refused", "remind", "gone", "ans.own", "ans.gone", "did.own", "late.no", "late.no.war", "late.yes", "day.own", "day.late", "day.no.war"]
		for t: String in ["war", "war_over", "war_other", "no", "yes", "own", "late", "late.war", "late.war_over"]:
			need.append("month." + t)
		for yn: String in ["no", "yes"]:
			need.append_array(["ask." + yn, "taken." + yn, "journal." + yn, "aim." + yn, "why." + yn, "fact.told_" + yn])
			for way: String in [EnvoyBearer.AS_IS, EnvoyBearer.KINDER, EnvoyBearer.RUDER]:
				need.append_array(["way.%s.%s" % [way, yn], "way.%s.%s.hint" % [way, yn], "ans.%s.%s" % [yn, way], "did.%s.%s" % [yn, way], "day.%s.%s" % [yn, way]])
				if yn == "no":
					need.append_array(["ans.no.%s.war" % way, "did.no.%s.war" % way])
		var m := {"realm_name": "the Free Cities", "ruler_name": "Aldo Wynn", "our_ruler_name": "Petra Coyle", "price_cp": 500, "until": 1440 * 9, "who": "Rowan Ash"}
		for k: String in need:
			if not w.has(k):
				bad.append([theme, k, "missing"])
		for k: String in w:
			var t := EnvoyAnswer.word(k, EnvoyAnswer.args_of(m).merged({"have": "7"}))
			if t.contains("{") or t.contains("\u2014") or (k.begins_with("day.") and t.length() > 38):
				bad.append([theme, k, t])
	ThemeData.set_active(was)
	u.check(bad.is_empty(), "EA9 every sentence is there and filled in, in both themes, and what is said in passing is short", bad)


# ------------------------------------------------------------------ the walked town

func _until(done: Callable, max_s: float) -> bool:
	var t := 0.0
	while t < max_s:
		if bool(done.call()):
			return true
		await process_frame
		t += minf(0.2, v.get_process_delta_time())
	return bool(done.call())


func _to(days: int, hour: float) -> void:
	@warning_ignore("integer_division")
	var day := _tick(v.session) / 1440
	v.living_clock.advance_minutes((day + days) * 1440 + int(hour * 60.0) - _tick(v.session))
	v.atmosphere_rig.set_hour(hour, true)
	v.living_clock.flush_jobs()
	for _i in 3:
		await process_frame


func _walked(saves: Array[String]) -> void:
	var j := await LJ.begin(self, "envoy_answer")
	if not u.check(bool(j["ok"]), "EA10 New Journey", j.get("error", "")):
		return
	v = j["v"]
	v.enable_autosave = false
	v.quick_save_base = saves[0]
	var res := v.action_quick_load()
	for _i in 20:
		await process_frame
	if not u.check(bool(res.get("ok", false)) and not EnvoyBearer.waiting(v.session, 0).is_empty(), "EA10 the journey with the envoy in it is opened", res.get("error", "")):
		return
	var me := ValleyEnvoyAnswer.of(v)
	var log := EnvoyAnswer.of(v.session)
	var ai := v.ai_director
	v.atmosphere_rig.set_hour(10.0, true)
	await _until(func() -> bool: return not log.now_of(0).is_empty(), 5.0)
	var at := ValleyEnvoyAnswer.spot(v)
	u.check(not ValleyEnvoyAnswer.stands(v).is_empty() and ai.residents.nav.box_index_at(Vector2(at.x, at.z), 0.3) < 0, "EA10 he stands outside the Flagon, on open ground", at)
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	LJ.stand(v, at + (Vector3(at.x - door.x, 0.0, at.z - door.z)).normalized() * 5.0, at)
	await LJ.walk_to(self, v, at, 1.4)
	await _until(func() -> bool: return LJ.prompt(v).contains("envoy"), 4.0)
	var words := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	var ids := LJ.card_ids(v)
	var before := String(me.card_spec(v)["body"]) if not me._shown.is_empty() else ""
	LJ.press_card(v, "ask")
	await process_frame
	print("  the envoy, before: %s\n  %s\n  asked: %s" % [words, before, me._before])
	u.check(words.contains("envoy") and ids == PackedStringArray(["ask", "close"]) and me._before != "", "EA10 the key speaks with him before there is any answer to bring", [words, ids])
	LJ.press_card(v, "close")
	await process_frame

	# EA11: whoever of the hall is about
	var a: ValleyResidents.Agent = null
	for h: float in [10.0, 12.0, 15.0]:
		v.atmosphere_rig.set_hour(h, true)
		await _until(func() -> bool: return ValleyEnvoyAnswer.asker(v) != null, 6.0)
		a = ValleyEnvoyAnswer.asker(v)
		if a != null:
			break
	if not u.check(a != null, "EA11 somebody of the hall is about"):
		return
	me.sync(v)
	var pin := MapKnowledge.of(v.session).mark_of(0, ValleyEnvoyAnswer.PIN_ASK)
	u.check(String(pin.get("state", "")) == "known" and String(pin.get("words", "")).contains(a.speaker), "EA11 a pin is on whoever asks for him", pin)
	LJ.stand(v, a.pos + Vector3(6.0, 0.0, 0.0), a.pos)
	var called := await _until(func() -> bool: return bool(log.now_of(0)["called"]), 15.0)
	u.check(called, "EA11 they call out as he comes by")
	var talk := ValleyTalk.of(v)
	var said := talk.talk_to(talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age}))
	var lines: Array = (said.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == ValleyEnvoyAnswer.KIND).map(func(l: Dictionary) -> String: return String(l["text"]))
	var menu: Array = (said.get("menu", []) as Array).map(func(r: Dictionary) -> String: return String(r["id"]))
	print("  %s asks: %s" % [a.speaker, "\n    ".join(lines)])
	u.check(lines.size() == 3 and "envoy:take" in menu and "envoy:no" in menu, "EA11 who wants what, what the answer is and why him, until when; and two rows", [lines.size(), menu])
	said = talk.choose("envoy:take")
	talk.close()
	await _until(func() -> bool: return v.hud.goal_text().contains("envoy"), 5.0)
	me.sync(v)
	var g := Goal.goal(v, 0)
	var qid := String(_quest(v.session).get("quest_id", "none"))
	var mark := MapKnowledge.of(v.session).mark_of(0, qid)
	print("  taken: %s\n  the goal: %s" % [said.get("lines", []), v.hud.goal_text()])
	u.check(String(_quest(v.session).get("status", "")) == "active" and v.hud.goal_text().contains("envoy") and String(g.get("key", "")) == qid and (g["pos"] as Vector3).distance_to(at) < 2.0
		and String(mark.get("state", "")) == "known" and String(MapKnowledge.of(v.session).mark_of(0, ValleyEnvoyAnswer.PIN_ASK).get("state", "")) == "faded", "EA11 the goal line, the mark and the pin are at the envoy", [v.hud.goal_text(), g, mark])
	var by_night := ValleyEnvoyAnswer.stands(v)
	v.atmosphere_rig.set_hour(22.0, true)
	for _i in 3:
		await process_frame
	u.check(not by_night.is_empty() and ValleyEnvoyAnswer.stands(v).is_empty() and me.interact_candidates(v, at, Vector3.FORWARD).is_empty(), "EA10 and nobody stands there by night")
	v.atmosphere_rig.set_hour(11.0, true)

	# EA12: said by the card's own button
	LJ.stand(v, at + (Vector3(at.x - door.x, 0.0, at.z - door.z)).normalized() * 4.0, at)
	await LJ.walk_to(self, v, at, 1.4)
	await _until(func() -> bool: return LJ.prompt(v).contains("envoy"), 4.0)
	await LJ.press(self, v, &"interact")
	ids = LJ.card_ids(v)
	for c: Dictionary in me.card_spec(v)["choices"]:
		print("    [%s] %s -- %s" % ["x" if bool(c["enabled"]) else " ", c["text"], c["hint"]])
	u.check(ids == PackedStringArray(EnvoyBearer.WAYS + ["close"]), "EA12 the card has the four ways and the way out", ids)
	var pressed := LJ.press_card(v, EnvoyBearer.KINDER)
	await process_frame
	u.check(pressed and String(log.slot(0)["after"][0]["way"]) == EnvoyBearer.KINDER and LJ.card_ids(v) == PackedStringArray(["close"]) and String(_quest(v.session)["status"]) == "completed", "EA12 it is said, and he answers", me.last_text)
	LJ.press_card(v, "close")
	me.sync(v)
	u.check(ValleyEnvoyAnswer.stands(v).is_empty() and String(MapKnowledge.of(v.session).mark_of(0, qid).get("state", "")) == "faded", "EA12 nobody waits at the Flagon any more, and the mark is gone")

	# EA13
	await _to(1, 11.0)
	var heard := false
	for _n in 12:
		var near: ValleyResidents.Agent = null
		for r: ValleyResidents.Agent in ai.residents.agents:
			if r.phase == ValleyResidents.PH_AT and r.age != "child" and near == null:
				near = r
		if near != null:
			LJ.stand(v, near.pos + Vector3(2.5, 0.0, 0.0), near.pos)
		heard = await _until(func() -> bool: return not me.barked.is_empty(), 8.0)
		if heard:
			break
	u.check(heard and me.barked.size() == 1, "EA13 the next day somebody names it in passing", me.barked)
	await _to(30, 11.0)
	var told: Array = []
	for r: ValleyResidents.Agent in ai.residents.agents:
		if r.age == "child" or r.phase == ValleyResidents.PH_AWAY or told.size() > 6:
			continue
		var x := talk.talk_to(talk._person_for({"key": r.key, "name": r.speaker, "role": String(r.person.get("role", "")), "age": r.age}))
		talk.close()
		told.append((x.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == ValleyEnvoyAnswer.KIND).map(func(l: Dictionary) -> String: return String(l["text"])))
	var n := told.filter(func(t: Array) -> bool: return not t.is_empty())
	u.check(n.size() == 1 and String(n[0][0]).contains("month"), "EA13 a month later one of those he talks to has the sentence, and no other", told)
	await LJ.finish(self, j)
