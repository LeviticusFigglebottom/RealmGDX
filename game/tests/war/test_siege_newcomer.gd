extends "res://tests/war/test_siege_own_town.gd"
## Cloud W (one standard for every quest): a siege of the town his journey begins in, met by somebody who wears no crown and holds no
## office, and what the screen gives him at every step: what am I doing, for whom, why, how big, what if I do not come.
##   SN1  it is told when it begins, and is no row in his journal before he has been to look
##   SN2  the lines' card, by the interact key; from then on the journal and the goal line have it, in words that name the town and the realm
##   SN3  a truce bought by the card's button: the line says until when, the market opens
##   SN4  a day on the walls by the button: the town has him for its man, and the line says that it is done for today
##   SN5  F5 and F9: the same row
##   SN6  the siege ends: somebody tells him, and the row ends as the town did
## SETUP by hand, as in test_siege_own_town: the war and the strong host, the purse, the fight closed as won.
##   godot --headless --path game --script res://tests/war/test_siege_newcomer.gd

var _at := 0


func _row_now() -> Dictionary:
	for t: Dictionary in v.session.quest_log.tasks(slot):
		if String(t["quest_id"]).begins_with("word_siege_"):
			return t
	return {}


## What the screen says now, for the page.
func _screen(step: String) -> String:
	await _frames(150)
	var line: String = v.hud.goal_text()
	var told: Array = _vs().caption_log.slice(_at)
	_at = _vs().caption_log.size()
	var r := _row_now()
	print("SCREEN | %s | line '%s' | told %s | row %s" % [step, line, str(told), str({"aim": r.get("aim"), "who": r.get("who"), "why": r.get("why"), "if_late": r.get("if_late"), "scale": r.get("scale"), "tracked": r.get("tracked")})])
	return line


func _journey() -> void:
	var sieged := await _besiege()
	_ok("SN1", "SETUP: the Chronicle lays siege to the town he is in", sieged, str(_row()))
	if not sieged:
		return
	var nm := String(v.session.settlement_name(town))
	var told := str(_vs().caption_log)
	await _screen("it begins")
	_ok("SN1", "he is told that it has begun and where to go who would help, and has no row before he has been to look", told.contains("lays siege to " + nm) and told.contains("finds the siege lines just ") and _row_now().is_empty(), told)
	var t := await _open_card()
	LJ.press_card(v, "leave")
	var line := await _screen("the lines' card read and left")
	var r := _row_now()
	_ok("SN2", "from the lines on the journal has it: the town, the realm, what he can do, and what comes of it without him", t != "" and String(r.get("aim", "")).begins_with("Help " + nm)
		and String(r.get("why", "")).contains("host of") and String(r.get("if_late", "")).contains(nm) and int(r.get("scale", 0)) == PlayerQuestLog.SCALE_TOWN and line.contains(nm), "line '%s'; %s" % [line, r])
	v.session.surfaces.credit_coin(slot, 4000)           # SETUP: the ransom
	v.session.purse.adopt(slot)
	await _open_card()
	var paid := LJ.press_card(v, "bargain")
	await _frames(3)
	LJ.press_card(v, "leave")
	await _screen("a truce bought")
	_ok("SN3", "a truce bought by the card: the row says until which day", paid and String(_row_now().get("aim", "")).begins_with("A truce holds before " + nm), str(_row_now().get("aim")))
	await _hours(24 * 3 + 2)
	while int((v.living_clock as LivingClock).get_hour()) < 9 if (v.living_clock as Object).has_method(&"get_hour") else false:
		await _hours(1)
	await _screen("the truce is over")
	_ok("SN3", "and when it is over the walls want him again", String(_row_now().get("aim", "")).begins_with("Help " + nm), str(_row_now().get("aim")))
	await _open_card()
	var up := LJ.press_card(v, "defend")
	await _frames(3)
	var vb := ValleyBattle.of(v)
	var fought := vb.is_active()
	if fought:
		vb.close_battle(RealmBattle.OUT_OURS)           # SETUP
		vb.clear_field()
	await _screen("a day on the walls")
	_ok("SN4", "a day on the walls: done for today, and come again", up and fought and String(_row_now().get("aim", "")).begins_with(nm + " holds for today"), str(_row_now().get("aim")))
	var qid := String(_row_now().get("quest_id", ""))
	var was := str(_row_now())
	var saved := await _save("newcomer")
	var loaded := await _load("newcomer")
	await _frames(150)
	_ok("SN5", "after F5 and F9 it is the same row", saved and loaded and str(_row_now()) == was, "%s / %s" % [was.left(160), str(_row_now()).left(160)])
	var days := 0
	var ended: int = _vs().state().history.size()
	while _vs().state().history.size() == ended and days < 40:             # SETUP: nobody mans the walls any more, and their host is strong
		_hosts(HOST_MEN)
		await _hours(24)
		days += 1
	await _screen("the siege is over")
	var e := v.session.quest_log.accepted_entry(slot, qid)
	var end := String((_vs().state().history.back() as Dictionary).get("outcome", "")) if not _vs().state().history.is_empty() else "none"
	var said := {"taken": "%s has fallen" % nm, "sacked": "%s has been sacked" % nm}.get(end, "siege of %s is lifted" % nm) as String
	_ok("SN6", "the siege ends after %d days (%s): it is told, and the row ends as the town did" % [days, end], _vs().state().history.size() > ended and String(e.get("status", "")) == ("failed" if end in ["taken", "sacked"] else "completed")
		and str(_vs().caption_log).contains(said), "%s: %s; %s" % [e.get("status", "none"), str(e.get("outcome_line", e.get("end_line", ""))), str(_vs().caption_log.slice(-2))])
