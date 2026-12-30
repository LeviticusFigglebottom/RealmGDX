extends SceneTree
## Lane N, the bounty post in the Flagon's hall and every notice board (QA AUDIT_13, rows 2 and 4): no row without a job behind it.
##   HB1 BOARD   in several worlds, at home and in every town of the roster, whatever hangs on the board can be taken, and stands in the journal then
##   HB2 POST    the post in the hall has bills of that board and no others; the first is taken with its row, is in the journey's journal and in the
##               evening's, and hangs there no more. In an inn without a journey nothing hangs
##   HB4 DAYS    the evening's journal dates the job by the journey's day, and a town's story counts its days down as the board does (it read
##               "0 days left" the morning after "3 days left")
##   HB3 WORDS   the pages of the hall speak as the house does: no slot, no number of a note, no "provision", no coin in one letter
## Planted: "own_bill" (the post offers a job of its own, as it did): HB2's rule finds it. The old lines of the hall: HB3's rule finds each
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_hall_board.gd [-- seeds=1,2]

const ActsT := preload("res://scenes/inn/inn_hearth_activities.gd")
const WORLDS := [["old_empire", 2], ["old_empire", 8]]
const WORKSHOP := "[Ss]lot \\{|[Ss]lot \\d|#\\{|#\\d|[Pp]rovision|goodwill [+(]|\\{quality\\}|[Ss]tipend|\\(\\d+s\\)|\\d+d6|[Tt]elemetry|\\baction above\\b|[Ii]nspected|\\b[A-Z]{5,}\\b"

var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String, detail := "") -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _run() -> void:
	var seeds := "1,2"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=")
	var empty: Array = []
	var n := 0
	var kinds := {}
	var first: ValleySession = null
	for sd in seeds.split(","):
		for w: Array in WORLDS:
			var s := ValleySession.new()
			if not bool(s.boot({"preset": w[0], "seed": int(sd), "jump_in_year": int(w[1]), "player_slots": [0]}).get("ok", false)):
				_ok(false, "HB1 the world is made", "%s of seed %s" % [w[0], sd])
				continue
			s.deeds.join_slot(0)
			if first == null:
				first = s
				_post(s)
			var home := int(s.active_settlement_id)
			var towns: Array = [home]
			for h: Dictionary in s.valley_map.hamlets:
				if int(h.get("settlement_id", 0)) != 0 and not towns.has(int(h["settlement_id"])):
					towns.append(int(h["settlement_id"]))
			for sid: int in towns:
				for row: Dictionary in s.quest_board.notices(0, sid):
					n += 1
					kinds[String(row["source"])] = int(kinds.get(String(row["source"]), 0)) + 1
					var why := jobless(s, row)
					if why != "":
						empty.append("seed %s, year %d, %s: \"%s\" (%s, %s): %s" % [sd, int(w[1]), s.settlement_name(sid), row["title"], row["source"], row["quest_id"], why])
	print("NOTE %d rows read: %s" % [n, str(kinds)])
	_ok(n > 10 and empty.is_empty(), "HB1 whatever hangs on a notice board can be taken, and stands in the journal then", "\n      ".join(PackedStringArray(empty)))
	_days(first)
	_words()
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


## Why the job of a board's `row` is none, "" where it is one: it is taken, and he has it.
static func jobless(s: ValleySession, row: Dictionary) -> String:
	var qid := String(row["quest_id"])
	if String(row["title"]).strip_edges() == "":
		return "it has no title"
	var had := s.quest_log.get_entries(0, "active").size()
	if not bool(row["accepted"]):
		var r := s.quest_board.accept(0, qid)
		if not bool(r.get("ok", false)):
			return "refused: %s" % r.get("error", "")
		if s.quest_log.get_entry(0, qid).is_empty() and s.quest_log.get_entries(0, "active").size() <= had:
			return "taken, and not in the journal"
	return ""


func _post(s: ValleySession) -> void:
	var own: Dictionary = {"s": s}
	var act := ActsT.new(0x5EED)
	root.add_child(act)
	act.build_stations(null, false)
	var log := PlayerQuestLog.new()
	act.bind_context({"quest_log": log, "journey": func() -> ValleySession: return own["s"], "settlement_id": int(s.active_settlement_id)})
	var on_board := s.quest_board.notices(0).map(func(r: Dictionary) -> String: return String(r["quest_id"]))
	var hang := act.bills(0)
	var read := act.perform_action("inn_bounty_post", "inspect_valley_contracts", 0)
	print("NOTE he reads: %s | %s" % [read.get("badge", ""), String(read.get("detail", "")).replace("\n", " / ")])
	var qid := String((hang[0] as Dictionary)["quest_id"]) if not hang.is_empty() else ""
	var took := act.perform_action("inn_bounty_post", "take_bill", 0)
	print("NOTE he takes it: %s | %s" % [took.get("badge", ""), took.get("detail", "")])
	_ok(not hang.is_empty() and hang.all(func(b: Dictionary) -> bool: return on_board.has(String(b["quest_id"])) and String(read["detail"]).contains(String(b["title"]))), "HB2 what hangs on the post hangs on the town's board", "%d of %d" % [hang.size(), on_board.size()])
	_ok(bool(took.get("ok", false)) and String(took.get("quest_id", "")) == qid and not log.get_entry(0, qid).is_empty() and s.quest_board.notices(0).any(func(r: Dictionary) -> bool: return String(r["quest_id"]) == qid and bool(r["accepted"]))
		and not act.bills(0).any(func(b: Dictionary) -> bool: return String(b["quest_id"]) == qid), "HB2 the first is taken: the board knows it, the evening's journal has it, and it hangs there no more", str(took.get("error", "")))
	_ok(int(log.get_entry(0, qid).get("accepted_tick", -1)) == int(s.chronicle.call(&"get_tick")), "HB4 the evening's journal dates it by the journey's day", str(log.get_entry(0, qid).get("accepted_tick", -1)))
	ActsT.planted = "own_bill"
	var bad := act.bills(0).filter(func(b: Dictionary) -> bool: return not on_board.has(String(b["quest_id"])))
	var refused := act.perform_action("inn_bounty_post", "take_bill", 0)
	ActsT.planted = ""
	_ok(bad.size() == 1 and not bool(refused.get("ok", true)) and log.get_entry(0, "belongard_road_salt_escort").is_empty(), "HB2 planted: a job the post alone knows is found, and is not promised to him", str(refused.get("badge", "")))
	own["s"] = null
	_ok(act.bills(0).is_empty() and not bool(act.perform_action("inn_bounty_post", "take_bill", 0).get("ok", true)), "HB2 without a journey nothing hangs there")
	act.prepare_for_teardown()
	act.queue_free()


class Host extends Node:
	var session: ValleySession = null


## The day after the story was taken: what the board says is left, and what the journal says.
func _days(s: ValleySession) -> void:
	var e := StoryEngine.of(s) if s != null else null
	if e == null:
		_ok(false, "HB4 the world has its stories")
		return
	e.join(0)
	e.advance(ValleyStories.snapshot(s))
	var rows := s.quest_board.notices(0).filter(func(r: Dictionary) -> bool: return String(r["source"]) == "story")
	if rows.is_empty():
		_ok(false, "HB4 a story of the town hangs on the board")
		return
	var qid := String((rows[0] as Dictionary)["quest_id"])
	if not bool((rows[0] as Dictionary)["accepted"]):
		s.quest_board.accept(0, qid)
	var h := Host.new()
	h.session = s
	var vs := ValleyStories.new()
	var was := e.day
	var said: Array = []
	for k in 3:
		vs._tell(h, e, 0)
		var on_board: Array = s.quest_board.notices(0).filter(func(r: Dictionary) -> bool: return String(r["quest_id"]) == qid)
		said.append([int((on_board[0] as Dictionary)["days_remaining"]), int(s.quest_log.get_entry(0, qid).get("days_remaining", -1))])
		e.day += 1
	e.day = was
	_ok(said.all(func(x: Array) -> bool: return x[0] == x[1]) and int(said[0][1]) == int(said[2][1]) + 2 and int(said[0][1]) >= 2, "HB4 a story's days in the journal are the board's, and count down", str(said))
	h.free()


func _words() -> void:
	var re := RegEx.create_from_string(WORKSHOP)
	var strings: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://ui/strings/en_ui.json")) as Dictionary)["strings"]
	var bad := PackedStringArray()
	var n := 0
	for k: String in strings:
		if k.begins_with("inn.hearth_activities.") or k.begins_with("inn.patron_tales_and_gear."):
			n += 1
			if re.search(str(strings[k])) != null:
				bad.append("%s: %s" % [k, str(strings[k])])
	_ok(n > 100 and bad.is_empty(), "HB3 the hall's pages speak as the house does (%d lines)" % n, "\n      ".join(bad))
	var old := ["Dusk Chorus (Flagon & Wayfarer Slot 0)", "Pinned rumour note #1: \"x\"", "Collected Innkeeper's Warmth Provision: +10 coppers road stipend", "Inspected 3 Belorgard Valley notices: Road-Salt Escort (18s)", "Roll 2d6 Bones first", "You drink a spiced hearth ale ({quality}) for {money}.", "They think better of you (goodwill +15, now 15)"]
	_ok(old.all(func(t: String) -> bool: return re.search(t) != null), "HB3 planted: each of the lines QA met is found")
