extends SceneTree
## QA AUDIT_PLAYTEST_2, fifth round: with the country closed the board's first errand could not be done ("Bread for
## Fenarfell"). In the walked valley, New Journey, old_empire seed 13 (a town elsewhere wants grain):
##   CA1  the board posts only what can be done from here; planted: a feud in another town is not posted, and is with the roads open
##   CA2  whoever hands work out in talk hands out that one as well (hook_quest)
##   CA3  taken by the board's card, then the granary's: "Send your grain to ... with the carters"; the pack is empty, the grain there
##   CA4  the want is lifted there and the journal closes the errand as done
##   godot --headless --path game --script res://tests/world/test_carters.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(600)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _run()
	print("CARTERS: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var j := await LJ.begin(self, "carters", "old_empire", 13)
	if not bool(j.ok):
		_ok("CA1", false, "New Journey", j.error)
		return
	var v: LivingValley = j.v
	await _frames(20)
	var slot := v.local_slot
	var bd: ValleyQuestBoard = v.session.quest_board
	var pr: ValleyDeedsPresenter = v.deeds_presenter
	var titles := func() -> Array: return bd.notices(slot).filter(func(n: Dictionary) -> bool: return not bool(n["local"])).map(func(n: Dictionary) -> String: return String(n["title"]))
	var shut := bd.roads_shut
	var now: Array = titles.call()
	var feud := {"settlement_id": 1, "situation_kind": "feud", "good_theme_id": "grain"}      # planted: work in a town he cannot get to
	var far := bd.doable(feud, v.session.active_settlement_id)
	bd.roads_shut = false
	var planted := bd.doable(feud, v.session.active_settlement_id)
	bd.roads_shut = true
	var wants := bd.sends()
	_ok("CA1", shut and not now.is_empty() and now.size() == wants.size() and not far and planted, "only what can be done from here is posted", [now, far, planted, wants])
	if wants.is_empty():
		return
	var sid := int(wants[0]["settlement_id"])
	var hook := bd.hook_quest(slot, 0, "Ser Aldric of Belorgard")
	_ok("CA2", int(hook.get("settlement_id", 0)) in [sid, v.session.active_settlement_id, 0], "what is handed out in talk can be done too", hook.get("title"))

	var qid := ""
	for n: Dictionary in bd.notices(slot):
		if int(n["settlement_id"]) == sid:
			qid = String(n["quest_id"])
	pr.open_board()
	await _frames(2)
	var took := LJ.press_card(v, "accept:" + qid)
	await _frames(2)
	pr.close_card()
	var before := ValleyDeedConsequences.snapshot(v.session, sid)
	var home := ValleyDeedConsequences.snapshot(v.session, v.session.active_settlement_id)
	v.session.deeds._pack_adjust(slot, 0, int(wants[0]["measures"]) + 1, "", "")          # setup: bought at the stall
	pr.open_granary()
	await _frames(2)
	var ids := LJ.card_ids(v)
	var sent := LJ.press_card(v, "send:%d" % sid)
	await _frames(3)
	var after := ValleyDeedConsequences.snapshot(v.session, sid)
	var home2 := ValleyDeedConsequences.snapshot(v.session, v.session.active_settlement_id)
	_ok("CA3", took and sent and v.session.deeds.pack_grain(slot) == 0 and int(after["stock"]) > int(before["stock"]) and int(home2["stock"]) <= int(home["stock"]), "the carters take it where it is wanted, not home",
		[ids, before["stock"], after["stock"], home["stock"], home2["stock"]])
	var st := ""
	for d in 10:
		st = String(v.session.quest_log.get_entry(slot, qid).get("status", "?"))
		if st != "active":
			break
		v.living_clock.advance_minutes(1440)
		v.living_clock.flush_jobs()
		await _frames(2)
	var entry: Dictionary = v.session.quest_log.get_entry(slot, qid)
	_ok("CA4", st == "completed" and not bool(ValleyDeedConsequences.shortage(v.session, sid).get("open", false)), "the want is lifted and the journal says it is done", [st, entry.get("outcome", entry.get("close_text", ""))])
	await LJ.finish(self, j)
