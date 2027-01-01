extends "res://tests/war/test_war_campaign_journey.gd"
## Cloud W (the lead, 31 December): a war that a small matter leads to, played from the first word to the last consequence, and the
## screen written down at every step (docs/cloud/w/WAR_PLAYED.md is made of this log).
## A beset crown, New Journey by buttons. A neighbour's envoy asks for some coppers; he is sent home; their herald brings the war; the
## levy, the march, the battle, the terms, the peace, and a week after it. By walking, the interact key and clicks.
##   SM1  the small matter is told by a person, and his card says who asks, how much, by when and what may come of a no
##   SM2  the war that comes of it is brought by a herald, and he says what it is about: the tribute that was refused
##   SM3  the town's board and the townsfolk can say why as well
##   SM4  what has changed in the town while it lasts can be read: prices, stalls, faces gone, the road
##   SM5  the war ends by terms he chooses, somebody tells him, and the board has it
##   SM6  a week later who went is back or named as fallen
##   SM7  the goal line speaks of the war; SM8 no scouts before the march; SM9 his town has one name in it; SM10 the foe's host that
##        goes home after the peace frightens nobody
##   -- --planted: the reason, the goal and the one name taken out: SM2, SM3, SM7 and SM9 must fail
## HARNESS: the days to the embassy are passed by the Chronicle (nobody waits a year for this row), autosave off.
## Run: godot --headless --path game --script res://tests/war/test_war_small_matter.gd        (exit = failures)

const WHY: Array[String] = ["tribute", "refused", "unpaid"]
const WAIT_DAYS := 900
const WEEK := 7

var _toasts: Array = []
var _heard_before: Dictionary = {}


func _run() -> void:
	print("== a war that a small matter leads to ==")
	if "--planted" in OS.get_cmdline_user_args():
		ValleyFirstHour.planted_no_crown = true
		RealmWatch.planted_two_names = true
		ValleyWarCampaign.planted_no_tribute = true
	await _journey_small()
	print("war_campaign_journey: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


static func refused_makes_war(ch: Object, r: Dictionary) -> bool:
	if not WW.embassy_first(ch, r):
		return false
	var e: Dictionary = (ch.call(&"embassies", int(r.ruler)) as Array)[0]
	if not bool(e.demand):
		return false
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 120)
	if not bool(ch.call(&"submit_directive", int(r.ruler), 0, int(DirectiveDesk.ENVOY_KINDS["send_home"]), int(e.town), 1)):
		return false
	ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 5)
	return not (ch.call(&"war_terms", int(r.ruler)) as Array).is_empty()


# ------------------------------------------------------------------ what the screen gives

func _says(t: String) -> String:
	return t.replace("\n", " ").strip_edges()


## One row of the page: the goal line, the open card, the journal, what was newly told.
func _screen(step: String) -> void:
	print("\n### %s  (%s)" % [step, p.clock()])
	print("  goal: %s" % _says(v.hud.goal_text()))
	if _card_text() != "":
		print("  card: %s" % _says(_card_text()).left(1100))
	for e: Dictionary in (v.session.quest_log.get_entries(v.local_slot, "active") if v.session.quest_log != null else []):
		print("  journal: %s" % _says(str(e.get("title", "")) + " | " + str(e.get("objective", e.get("text", "")))).left(300))
	var j: Array = v.session.notice_feed.get_journal(v.local_slot)
	for q: Dictionary in j:
		var k := String(q.get("text", ""))
		if k != "" and not _heard_before.has(k):
			_heard_before[k] = true
			print("  notice: %s" % _says(k).left(420))
	for q: Dictionary in _wc().log_lines:
		var k2 := "%d|%s" % [int(q.t), String(q.text)]
		if not _heard_before.has(k2):
			_heard_before[k2] = true
			print("  told (%s): %s" % [String(q.kind), _says(String(q.text)).left(420)])


## The town as somebody who knows it finds it: prices, who keeps a stall, who is gone, who is on the road.
func _town(when: String) -> Dictionary:
	var s := v.session
	var out := {"prices": {}, "away": [], "board": [], "road": [], "stock": {}, "besieged": false}
	for g: Variant in ValleySurfaces.BASE_PRICES:
		out.prices[String(g)] = s.surfaces.buy_price(g)
	var rw := RealmWatch.register(s)
	for k: String in rw.absent_keys:
		out.away.append("%s:%s" % [k, str(rw.absent_keys[k])])
	for b: Dictionary in s.quest_board.get(&"proclamations"):
		out.board.append(_says(String(b.get("title", "")) + ": " + String(b.get("text", ""))))
	var vl := ValleyLife.of(v)
	var rl: Object = vl.provider("roadlife") if vl != null else null
	var kinds := {}
	if rl != null:
		for q: Dictionary in rl.call(&"parties_near", v, v.player_actor.global_position, 400.0):
			kinds[String(q.get("kind", "?"))] = int(kinds.get(String(q.get("kind", "?")), 0)) + 1
	out.road = kinds
	out["pressure"] = str(s.get(&"town_pressure"))
	print("  TOWN %s: prices %s; away %s; road %s" % [when, str(out.prices), str(out.away), str(out.road)])
	for t: String in out.board.slice(0, 6):
		print("  board: %s" % t.left(420))
	return out


## A talk with every resident who can be met, asked what a stranger asks. What of it speaks of the war.
func _folk(words: Array) -> Array:
	var talk := ValleyTalk.of(v)
	var hit: Array = []
	for k: String in v.ai_director.residents.by_key:
		var npc: int = v.session.deeds.person_by_key(k)
		if npc == 0 or RealmWatch.register(v.session).absent_keys.has(k):       # who is with the levy is not there to be asked
			continue
		var r: Dictionary = talk.talk_to(npc)
		if r.is_empty() or not talk.is_open():
			continue
		var said: Array = (r.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.get("text", "")))
		for m: Dictionary in r.get("menu", []):
			if String(m.get("id", "")).begins_with("topic:") and talk.is_open():
				for l2: Dictionary in (talk.choose(String(m.id)) as Dictionary).get("lines", []):
					said.append(String(l2.get("text", "")))
		if talk.is_open():
			talk.close()
		for t: String in said:
			if words.any(func(w: String) -> bool: return t.to_lower().contains(w)):
				hit.append([k, _says(t)])
		await _frames(1)
	return hit


## The open row of the journal whose quest begins so (PlayerQuestLog.tasks), {} for none.
func _row(part: String) -> Dictionary:
	WordGiven.sync(v)
	for q: Dictionary in v.session.quest_log.tasks(v.local_slot):
		if String(q["quest_id"]).begins_with(WordGiven.QUEST + part):
			return q
	return {}


# ------------------------------------------------------------------ the journey

func _journey_small() -> void:
	var sd := WW.crown_where("", "beset", refused_makes_war, 11, true)
	if sd == 0:
		sd = WW.crown_where("", "middling", refused_makes_war, 11, true)
	_ok("SMALL", "there is a world of twenty where a tribute refused brings a war", sd != 0, "seed %d" % sd)
	if sd == 0 or not await _boot("small", "beset", sd):
		_ok("SMALL", "New Journey boots the valley", false)
		return
	print("  boot: %s" % str(p.boot_info).left(900))
	_screen("0 arrived")
	await _close_cards()
	var before := await _town("in peace")
	var desk := v.session.directive_desk()
	var ch: Object = v.session.chronicle
	var days := 0
	while desk.embassies(v.local_slot).is_empty() and days < WAIT_DAYS and int(_pol().get("wars", 0)) == 0:
		ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
		days += 1
	var asked: Array = desk.embassies(v.local_slot)
	if not _yes("SM1", "a neighbour's court turns to him", not asked.is_empty() and bool(asked[0].demand), "after %d days, %s" % [days, str(asked).left(300)]):
		await _quit_journey()
		return
	var came := await _hear_person("embassy", "Hear the envoy")
	_screen("1 the envoy")
	var text := String(came.text)
	_ok("SM1", "told by a person, with who, how much, by when, and what may come of a no", bool(came.ok) and text.contains(String(asked[0].ruler_name)) and text.contains("%d coin" % int(asked[0].coin))
		and text.contains("days from now") and text.contains("host"), String(came.detail))
	await _click("embassy_later")
	var row := _row("envoy_")
	_ok("SM11", "the envoy let wait stands in the journal, the realm's size, with his last day", int(row.get("scale", -1)) == 2 and int(row.get("due", -1)) * 1440 <= int(asked[0].until) and int(row.get("due", -1)) >= int(ch.call(&"get_tick")) / 1440 and String(row.get("if_late", "")) != "", str(row))
	came = await _again()
	var eve := await _town("on the eve, the envoy waiting")
	var got := await _click("send_home:")
	await _frames(200)
	var early := v.hud.goal_text()
	_screen("2 sent home (%s)" % got)
	if not _yes("SM2", "a war comes of it", int(_pol().get("wars", 0)) == 1, "wars %s" % str(_pol().get("wars"))):
		await _quit_journey()
		return
	var h := await _hear_person("brought", "Hear the herald")
	_screen("3 the herald")
	var why := func(t: String) -> bool: return WHY.any(func(w: String) -> bool: return t.to_lower().contains(w))
	_ok("SM2", "their herald brings it, and says what it is about", String(h.text) != "" and why.call(String(h.text)), String(h.text).left(700))
	print("  the war's row: %s" % str(ch.call(&"war_terms", _me_small())).left(700))
	await _click("stand")
	await _frames(20)
	_screen("4 to arms")
	await _frames(60)
	_ok("SM7", "and not before the herald is heard", not early.contains(ValleyFirstHour.short_realm(String(asked[0].realm_name))) and not early.to_lower().contains("war"), early)
	var goal_word := String(p.v.hud.goal_text())
	_ok("SM7", "the goal line speaks of the war, and of the hour it marches", goal_word.contains(ValleyFirstHour.short_realm(String(asked[0].realm_name))) and goal_word.contains("08:00"), goal_word)
	_ok("SM11", "who was answered is out of the journal", _row("envoy_").is_empty())
	row = _row("war_")
	_ok("SM11", "the war stands there: who, why, the day and the hour of the march", int(row.get("scale", -1)) == 2 and int(row.get("due_hour", -1)) == 8 and why.call(String(row.get("why", ""))) and bool(row.get("tracked", false)), str(row))
	_ok("SM8", "no scouts before the hosts have marched", _told("warning").is_empty(), str(_told("warning")))
	await _table()
	_screen("5 the map table")
	await _click("war_stands")
	_screen("5b how the war stands")
	await _close_cards()
	var slept := await _flagon("sleep")
	await _close_cards()
	_screen("6 the night (slept %s)" % str(slept))
	var war := await _town("on the first day of the war")
	var said := await _folk(["war", "host", "levy", "tribute", "herald"])
	for x: Array in said.slice(0, 24):
		print("  says %s: %s" % [x[0], String(x[1]).left(260)])
	_ok("SM3", "the board's own word of the war says why", (war.board as Array).any(func(t: String) -> bool: return t.begins_with("War with") and why.call(t)), str((war.board as Array).filter(func(t: String) -> bool: return t.to_lower().contains("war"))).left(700))
	_ok("SM3", "somebody of the town can say why", said.any(func(x: Array) -> bool: return why.call(String(x[1]))), "%d sentences about the war" % said.size())
	var waited := await _hours_until(func() -> bool: return not _told("battle").is_empty() or ValleyBattle.of(v).is_active() or not ValleyBattle.of(v).history.is_empty(), 40)
	var t_end := Time.get_ticks_msec() + 200000
	while ValleyBattle.of(v).is_active() and Time.get_ticks_msec() < t_end:
		await _frames(10)
	_screen("7 the battle, after %d hours" % waited)
	if not _told("battle").is_empty():
		var r := await _hear_person("word", "Hear the messenger")
		_screen("8 the runner (%s)" % str(r.ok))
		await _click("messenger_go")
	var during := await _town("after the battle")
	await _hear_person("terms", "Hear the envoy", 150.0)
	_screen("9 the terms")
	var ids := Array(_card_ids()).filter(func(id: String) -> bool: return id.begins_with("terms_"))
	_ok("SM5", "terms are brought, with a price", not ids.is_empty(), str(_card_ids()))
	if not ids.is_empty():
		var pay := ids.filter(func(id: String) -> bool: return id.contains("tribute"))
		await _click(String((pay if not pay.is_empty() else ids)[0]))
	await _frames(30)
	_screen("10 the peace")
	await _close_cards()
	_ok("SM5", "the war is over, he is told, and the board has it", int(_pol().get("wars", 0)) == 0 and not _told("peace").is_empty()
		and (v.session.quest_board.get(&"proclamations") as Array).any(func(b: Dictionary) -> bool: return String(b.get("text", "")).contains("Peace with")), str(_told("peace")).left(400))
	_ok("SM11", "with the peace its row is closed", _row("war_").is_empty())
	for _d in WEEK:
		v.living_clock.advance_minutes(1440)
		await _frames(20)
		await _close_cards()
	_screen("11 a week later")
	var after := await _town("a week after the peace")
	var left := (after.away as Array).filter(func(a: String) -> bool: return a.ends_with(":levy"))
	_ok("SM6", "nobody of the town is still away with a levy that went home", left.is_empty(), "before %s, war %s, battle %s, after %s" % [str(before.away), str(war.away), str(during.away), str(after.away)])
	var end := await _folk(["war", "peace", "levy", "tribute", "fell", "died", "dead"])
	for x: Array in end.slice(0, 24):
		print("  says %s: %s" % [x[0], String(x[1]).left(260)])
	var stale := end.filter(func(x: Array) -> bool: return String(x[1]).contains("drafting for the levy") or String(x[1]).contains("in bed"))
	_ok("SM6", "a week after the peace nobody is drafted, and who fell did not die in bed", stale.is_empty() and not end.is_empty(), str(stale).left(400))
	var moved := (eve.prices as Dictionary).keys().filter(func(g: String) -> bool: return int(eve.prices[g]) != int(war.prices[g]) or int(eve.prices[g]) != int(during.prices[g]))
	_ok("SM4", "the war can be read in the town: prices, faces gone, or the road", not moved.is_empty() and (not (war.away as Array).is_empty() or not (during.away as Array).is_empty() or str(war.road) != str(eve.road)),
		"prices moved: %s; away %s; road %s then %s" % [str(moved), str(during.away), str(eve.road), str(war.road)])
	var twin := String(((ch.call(&"get_settlements") as Array).filter(func(t: Dictionary) -> bool: return int(t.id) == v.session.active_settlement_id)[0] as Dictionary).name)
	var two := _heard_before.keys().filter(func(t: String) -> bool: return twin != v.session.settlement_name() and t.contains(twin))
	_ok("SM9", "his own town has one name in all that is told of the war", two.is_empty(), "%s: %s" % [twin, str(two).left(500)])
	var foe := String(asked[0].realm_name)
	var frights := _heard_before.keys().filter(func(t: String) -> bool: return t.contains("marches on") and t.to_lower().contains(foe.to_lower()))
	_ok("SM10", "after the peace nobody cries out the host that goes home", frights.is_empty(), str(frights).left(400))
	await _quit_journey()


func _yes(gate: String, label: String, cond: bool, detail := "") -> bool:
	_ok(gate, label, cond, detail)
	return cond


## The envoy let wait asks again after a day (the living clock's day: the market settles its prices, which the days run by the Chronicle do not).
func _again() -> Dictionary:
	v.living_clock.advance_minutes(1445)
	await _frames(40)
	return await _hear_person("embassy", "Hear the envoy")


func _me_small() -> int:
	return int(v.session.directive_desk().person_of(v.local_slot))
