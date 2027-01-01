extends SceneTree
## "Wilkin's Wagon", the first line, on a booted ValleySession (no scene), headless:
##   WL01  the words: every paragraph, aim, pin and title stands in the string table, and no name is left unfilled
##   WL02  the line as Marta gives it: each thing learnt is a paragraph of ONE journal entry and one pop-up, the aim follows,
##         the places are marked, and home pays once (60 coppers, 40 for the crag, and her latch-token)
##   WL03  without Marta: the wagon found first, the boy found first, and the crag cleared first all lead home
##   WL04  no, and let go: nothing is paid, nothing is taken, others may ask again, and he may still say yes
##   WL05  the boy's week: the sergeant goes at noon of the seventh day, never while the hero is on the way or has sent him home
##   WL06  nobody else asks while the line is open; planted: everybody at once is seen
##   WL07  Ser Aldric's yard is a course beside it: it counts unasked, differs by discipline and gives its keepsake once
##   WL08  the same deeds on two fresh sessions give the same state
##   WL09  the open world: nothing in the journal is open and nothing is marked as asked, but the wagon still begins the line
##   godot --headless --path game --script res://quests/tests/test_orientation_line.gd

const U := preload("res://people/tests/t_util.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")
const ENTRY := "orient_wilkin"
const BED := "orient_bed"
const WHOLE := [["at_flagon", 1], ["spoke", 1], ["heard", 1], ["yes", 1], ["aldric", 1], ["lesson", 1], ["lesson", 2], ["lesson", 3],
	["maud", 1], ["lent", 1], ["gorm", 1], ["crag", 1], ["tally", 1], ["met", 1], ["sent", 1], ["home", 1]]

var _pops: Array[String] = []


func _boot() -> ValleySession:
	var s := ValleySession.new()
	return s if bool(s.boot({"seed": 7, "player_slots": [0], "jump_in_year": 1}).get("ok", false)) else null


func _line(s: ValleySession, flavour := "blade") -> OrientationLine:
	var l := LineT.of(s)
	_pops.clear()
	l.told_him.connect(func(_slot: int, p: String) -> void: _pops.append(p))
	l.offer(0, flavour)
	l.begin(0)
	s.purse.reconcile(0)
	return l


func _facts(l: OrientationLine, names: Array) -> void:
	for n: String in names:
		l.set_fact(0, n)


func _pins(s: ValleySession) -> Array:
	return s.surfaces.player_state(0).map_pins.map(func(p: Dictionary) -> String: return String(p.label))


func _initialize() -> void:
	var u = U.new("orientation_line")
	# ---- WL01
	var table: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://ui/strings/en_ui.json")) as Dictionary)["strings"]
	var missing: Array = []
	var bare := LineT.new()
	bare.offer(0, "blade")
	for para: String in ["yes", "no", "let_go", "old", "asked", "old_crag", "aldric", "gorm", "tally", "tally_first", "met_first", "sent", "home", "sergeant"]:
		if not table.has("quest.wilkin.para." + para):
			missing.append(para)
	for st: String in WilkinLine.STEPS:
		if not table.has("quest.wilkin.aim." + st) or not table.has("quest.wilkin.pin." + String(WilkinLine.PLACE[st])):
			missing.append(st)
	for k: String in table:
		if k.begins_with("quest.wilkin.") and (String(table[k]).strip_edges() == "" or String(table[k]).contains("Step ")):
			missing.append(k)
	for k: String in ["bed.title", "wilkin.title", "para.yes", "aim.aldric"]:
		if bare.say(k).contains("{") or bare.say(k).contains("quest."):
			missing.append("unfilled " + k)
	u.check(missing.is_empty(), "WL01 every paragraph, aim, pin and title of the line is in the string table", missing)

	# ---- WL02
	var s := _boot()
	u.check(s != null, "a valley session boots")
	if s == null:
		quit(u.finish())
		return
	var l := _line(s)
	var coin0 := s.purse.coin(0)
	var items0 := s.m9_world.item_ledger.list_items(0).size()
	u.check(l.is_active(0) and l.current_step_id(0) == "flagon" and l.entry_id(0) == BED and s.quest_log.get_entries(0, "active").size() == 1
		and l.aim(0, 15 * 60) == WilkinLine.words("aim.flagon"), "WL02 a journey opens with a bed for the night, one entry, one aim", [l.current_step_id(0), l.aim(0, 900)])
	var steps: Array = []
	var one_entry := true
	var paid_early := false
	for row: Array in WHOLE:
		l.set_fact(0, String(row[0]), int(row[1]))
		if steps.is_empty() or steps[-1] != l.current_step_id(0):
			steps.append(l.current_step_id(0))
		one_entry = one_entry and s.quest_log.get_entries(0, "active").size() <= 1
		if String(row[0]) != "home":
			paid_early = paid_early or s.purse.coin(0) != coin0
			if l.current_step_id(0) in ["aldric", "crag", "barrow"]:
				one_entry = one_entry and String(s.quest_log.get_entry(0, ENTRY)["objective"]) == l.aim(0, posmod(int(s.chronicle.get_tick()), 1440))
	u.check(steps == ["flagon", "ask", "aldric", "crag", "wagon", "barrow", "clear", "home", ""], "WL02 it goes from the Flagon to Aldric, the crag, the barrow and home", steps)
	u.check(one_entry and String(s.quest_log.get_entry(0, BED)["status"]) == "completed", "WL02 never two of its entries open at once, and the journal says the aim on the screen")
	var e := s.quest_log.get_entry(0, ENTRY)
	u.check(_pops == ["yes", "aldric", "gorm", "tally", "sent", "home"] and (e["notes"] as Array) == _pops.map(func(p: String) -> String: return l.say("para." + p)) and String(e["status"]) == "completed",
		"WL02 one entry grew by a paragraph with each thing learnt, and each was said once", [_pops, e.get("notes")])
	s.purse.reconcile(0)
	var got: Array = s.m9_world.item_ledger.list_items(0).slice(items0).map(func(it: ItemModel) -> String: return it.display_name)
	u.check(not paid_early and s.purse.coin(0) - coin0 == 100 and got == ["Flagon latch-token"], "WL02 home pays sixty coppers, the captain's forty for the crag and her latch-token, and nothing before", [s.purse.coin(0) - coin0, got])
	var pins := _pins(s)
	u.check(["flagon", "yard", "crag", "barrow"].all(func(p: String) -> bool: return pins.count(WilkinLine.words("pin." + p)) == 1), "WL02 each place is marked once", pins)
	u.check(l.status(0) == LineT.ST_COMPLETE and not l.set_fact(0, "yes") and l.set_fact(0, "howe") and l.room_is_free(0), "WL02 it ends, the Howe may still be spoken of, and her bed is free for good")

	# ---- WL03
	var ways := {"the wagon first": ["tally"], "the crag, then the wagon": ["crag", "tally"], "the boy first": ["met"], "only the fight": ["gorm"]}
	var bad: Array = []
	for w: String in ways:
		var sw := _boot()
		var lw := _line(sw)
		_facts(lw, ways[w])
		var on := lw.current_step_id(0)
		_facts(lw, ["tally", "met", "sent", "home"] if w == "only the fight" else ["met", "sent", "home"])
		if on == "flagon" or lw.status(0) != LineT.ST_COMPLETE or String(sw.quest_log.get_entry(0, ENTRY).get("status", "")) != "completed" or _pops.is_empty():
			bad.append([w, on, lw.status(0), _pops.duplicate()])
		sw.release()
	u.check(bad.is_empty(), "WL03 who never spoke with Marta comes by the line at the wagon, the fight or the door, and it ends at home", bad)

	# ---- WL04
	var s4 := _boot()
	var l4 := _line(s4)
	var c4 := s4.purse.coin(0)
	_facts(l4, ["spoke", "heard", "no"])
	var refused := [l4.status(0), l4.current_step_id(0), l4.holds_others(0), l4.room_is_free(0)]
	_facts(l4, ["yes"])
	var back := [l4.status(0), l4.current_step_id(0), l4.room_is_free(0)]
	var gone := l4.let_go(0)
	var let := [l4.status(0), l4.fact(0, "no"), l4.aim(0, 600), l4.let_go(0)]
	s4.purse.reconcile(0)
	u.check(refused == [LineT.ST_WAITING, "", false, false] and back == [LineT.ST_ACTIVE, "aldric", true] and gone and let == [LineT.ST_WAITING, 2, "", false]
		and s4.purse.coin(0) == c4, "WL04 refused, taken up after all, and let go: nothing is paid for it", [refused, back, let])

	# a night in her house with her question open: the bed is found, and what is left is hers
	for how: Array in [[["at_flagon"], "old"], [["at_flagon", "spoke"], "old"], [["at_flagon", "spoke", "heard"], "asked"]]:
		var sn := _boot()
		var ln := _line(sn)
		_facts(ln, how[0])
		var was := sn.quest_log.get_entries(0, "active").size()
		_pops.clear()
		_facts(ln, ["watch"])
		u.check(was == 1 and _pops == [how[1]] and sn.quest_log.get_entries(0, "active").size() == 1 and ln.entry_id(0) == ENTRY and ln.current_step_id(0) == "ask",
			"WL04 after a night in her house, %s: one entry open, and it is hers" % str(how[0]), [was, _pops])
		sn.release()

	# ---- WL05
	var f := {"heard": 1, "yes": 1}
	var began := 3 * 1440 + 900
	var noon := 10 * 1440 + 720
	u.check(not WilkinLine.sergeant_goes(f, began, noon - 1, false) and WilkinLine.sergeant_goes(f, began, noon, false)
		and not WilkinLine.sergeant_goes(f, began, noon + 5000, true) and not WilkinLine.sergeant_goes({"heard": 1, "sent": 1}, began, noon + 5000, false)
		and not WilkinLine.sergeant_goes({"spoke": 1}, -1, noon, false),
		"WL05 the sergeant goes at noon of the seventh day, waits for one who is on the way, and not at all once the boy is sent home")
	var s5 := _boot()
	var l5 := _line(s5)
	_facts(l5, ["spoke", "heard", "yes"])
	var t5 := l5.term_day(0) * 1440 + 720
	var early := l5.see_the_week(0, t5 - 1, false) or l5.see_the_week(0, t5, true)
	u.check(not early and l5.see_the_week(0, t5 + 60, false) and l5.status(0) == LineT.ST_COMPLETE and _pops[-1] == "sergeant" and int(l5.state(0)["coin_cp"]) == 0,
		"WL05 and then it is over, told, and unpaid", [early, l5.status(0), _pops])

	# ---- WL06
	var s6 := _boot()
	var l6 := _line(s6)
	var se: StoryEngine = StoryEngine.of(s6)
	var held := [LineT.holds(s6, 0), se.held(0), se.hushed(0, "what_you_left_behind")]
	LineT.planted_all_at_once = true
	var planted := [LineT.holds(s6, 0), se.held(0)]
	LineT.planted_all_at_once = false
	_facts(l6, ["spoke", "heard", "no"])
	u.check(held == [true, true, true] and planted == [false, false] and not LineT.holds(s6, 0) and not se.held(0),
		"WL06 no great line and no errand comes to him until this one is ended, refused or let go; planted, they all would", [held, planted])

	# ---- WL07
	var reqs := {}
	var gifts := {}
	for fl: String in LineT.FLAVOURS:
		reqs[JSON.stringify(LineT.requirements("yard", fl)) + JSON.stringify(LineT.lesson_order(fl))] = true
		gifts[String(LineT.step_reward("yard", fl).get("item", ""))] = true
	var s7 := _boot()
	var l7 := _line(s7)
	var n7 := s7.m9_world.item_ledger.list_items(0).size()
	var first := l7.next_lesson(0)
	l7.take_course(0)
	var guard := 0
	while l7.next_lesson(0) != "" and guard < 60:
		guard += 1
		l7.record(0, l7.next_lesson(0))
	l7.keepsake(0)
	u.check(reqs.size() == 4 and gifts.size() == 4 and first != "" and not l7.yard_open(0) and not l7.in_course(0) and l7.current_step_id(0) == "flagon"
		and s7.m9_world.item_ledger.list_items(0).size() == n7 + 1, "WL07 the yard teaches each discipline its own, moves the line nowhere and gives its keepsake once", [reqs.size(), gifts.size(), guard])

	# ---- WL08
	var hashes := {}
	for i in 2:
		var sh := _boot()
		var lh := _line(sh, "staff")
		for row: Array in WHOLE:
			lh.set_fact(0, String(row[0]), int(row[1]))
		hashes[lh.state_hash(0)] = true
		sh.release()
	u.check(hashes.size() == 1, "WL08 the same deeds give the same state", hashes)

	# ---- WL09
	var s9 := _boot()
	var l9 := _line(s9)
	u.check(l9.wait_for_him(0) and l9.current_step_id(0) == "" and s9.quest_log.get_entries(0, "active").is_empty() and not l9.holds_others(0),
		"WL09 the open world asks nothing of him")
	_facts(l9, ["tally"])
	u.check(l9.is_active(0) and l9.current_step_id(0) == "barrow" and s9.quest_log.get_entries(0, "active").size() == 1 and _pops == ["tally_first"],
		"WL09 and the wagon begins it all the same", [l9.status(0), _pops])

	# ---- WL11
	var sw := _boot()
	var lw := _line(sw, "blade")
	var let_lie: Dictionary = lw._slots[0]
	var weeks := []
	for ago: int in [LineT.UNTOUCHED_MIN - 1, LineT.UNTOUCHED_MIN]:
		let_lie["offered_tick"] = lw._tick() - ago
		weeks.append(lw.rests(0) and not lw.holds_others(0) and lw.free_for(0) == 0)
	lw.set_fact(0, "spoke")
	u.check(weeks == [false, true] and not lw.rests(0) and lw.holds_others(0) and lw.free_for(0) == -1 and lw.is_active(0), "WL11 untouched for a week it steps back; one word with Marta and it is there again", [weeks, lw.rests(0)])

	# ---- WL10
	var sx := _boot()
	var lx := _line(sx, "staff")
	for row: Array in WHOLE:
		lx.set_fact(0, String(row[0]), int(row[1]))
	var end: Dictionary = lx._slots[0]
	var seen := []
	for ago: int in [0, LineT.JUST_HOME_MIN - 1, LineT.JUST_HOME_MIN]:
		end["finished_tick"] = lx._tick() - ago
		seen.append([lx.home_for(0) if lx._tick() >= ago else ago, lx.holds_others(0) if lx._tick() >= ago else ago < LineT.JUST_HOME_MIN])
	u.check(seen == [[0, true], [LineT.JUST_HOME_MIN - 1, true], [LineT.JUST_HOME_MIN, false]], "WL10 the evening he brought Wilkin home is his still, for three hours", seen)
	quit(u.finish())
