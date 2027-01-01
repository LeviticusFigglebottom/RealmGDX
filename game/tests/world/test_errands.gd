extends SceneTree
## The residents' errands (data/quests/errands.json, ValleyErrands; docs/cloud/mq/GENERATED.md): the rules, no scene. The walked half,
## by keys, is test_errands_walked.gd.
##   ER1  ten errands of ten residents, each sound: two ways with ends of their own, everybody in it lives in the town, no name
##        left unfilled; planted: an errand with one way, one with a stranger, one whose sequel says nothing, are caught
##   ER2  each of the twenty ends played: "completed", the purse moves by what was said, nothing is offered twice
##   ER3  days later it is told: by the one it touched when he goes there, else word is sent after him; once, with what goes with it
##   ER4  three in hand and nobody asks a fourth; left too long it is over, and the journal says so
##   ER6  a mod pack's notice without a giver is no townsman's own work (planted: it was, and the talk broke off)
##   ER5  saved and read back in the middle: the same
##   godot --headless --path game --script res://tests/world/test_errands.gd      (about half a minute)

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _world() -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 11, "preset": "old_empire", "player_slots": [0], "jump_in_year": 5})
	s.deeds.join_slot(0)
	return s


## What is wrong with a row ("" when it is sound).
func _fault(s: ValleySession, r: Dictionary) -> String:
	var book := s.quest_board.errand_book()
	var keys: Array = [String(r["giver"])]
	var texts: Array = [r["hook"], r["ask"], r["objective"]]
	if (r["ways"] as Array).size() != 2:
		return "not two ways"
	if r.has("step"):
		keys.append(String(r["step"]["at"]))
		texts.append_array([r["step"]["label"], r["step"]["says"], r["step"]["objective"]])
	var ends: Array = []
	for w: Dictionary in r["ways"]:
		keys.append_array([String(w["at"]), String(w["after"]["who"])])
		if w.has("deed"):
			keys.append(String(w["deed"]["to"]))
		texts.append_array([w["label"], w["says"], w["did"], w["after"]["text"]])
		ends.append([w["says"], w["after"]["who"], w["after"]["text"], int(w.get("pay", 0)) - int(w.get("cost", 0))])
		if String(w["after"]["text"]).length() < 40 or int(w["after"]["days"]) < 1:
			return "nothing comes of %s" % w["id"]
	if ends[0][0] == ends[1][0] or ends[0][2] == ends[1][2]:
		return "both ways end the same"
	for k: String in keys:
		if s.deeds.person_by_key(k) == 0:
			return "nobody is called %s" % k
	for t: String in texts:
		if t == "" or book.named(t).contains("{") or book.named(t).contains("someone"):
			return "words: " + t
	return ""


const Reader := preload("res://tests/errands/screen_reader.gd")


func _initialize() -> void:
	var s := _world()
	var book := s.quest_board.errand_book()
	var rows := book.asked_rows()
	var braces: Array = []
	for r: Dictionary in rows:
		var told: Dictionary = book.quest_of(r)["surfaces"]
		for k: String in told:
			if String(told[k]).contains("{") or String(told[k]).contains("}"):
				braces.append([r["id"], k, told[k]])
	_ok("ER9", braces.is_empty() and rows.any(func(r: Dictionary) -> bool: return String(r["objective"]).contains("{")), "an errand is told with names, never with braces (planted: the rows themselves have them)", braces)
	var bad: Array = []
	var givers := {}
	for r: Dictionary in rows:
		givers[String(r["giver"])] = true
		if _fault(s, r) != "":
			bad.append([r["id"], _fault(s, r)])
	var one: Dictionary = (rows[0] as Dictionary).duplicate(true)
	one["ways"].pop_back()
	var stranger: Dictionary = (rows[1] as Dictionary).duplicate(true)
	stranger["ways"][0]["at"] = "nobody_known"
	var mute: Dictionary = (rows[2] as Dictionary).duplicate(true)
	mute["ways"][1]["after"]["text"] = ""
	var caught := [one, stranger, mute].map(func(r: Dictionary) -> String: return _fault(s, r))
	_ok("ER1", rows.size() == 10 and givers.size() == 10 and bad.is_empty() and not caught.has(""), "ten errands of ten people, all sound; three planted faults caught", [rows.size(), bad, caught])

	# ER7: before whoever he goes to for another, each row says which errand it belongs to, and nobody asks him something of their own first
	var dumb: Array = []
	for r: Dictionary in rows:
		for row: Dictionary in (([r["step"]] if r.has("step") else []) + (r["ways"] as Array)):
			var about := "%s %s %s" % [r["title"], r["objective"], r.get("step", {}).get("objective", "")]
			if Reader.shared(RegEx.create_from_string("\\{[a-z_]+\\}").sub(String(row["label"]), "", true), RegEx.create_from_string("\\{[a-z_]+\\}").sub(about, "", true)) == 0:
				dumb.append([r["id"], row["label"]])
	book.take_asked(0, "the_whistle")
	var his := book.asks(0, "orin_forge")
	ValleyErrands.planted_all_at_once = true
	var both := book.asks(0, "orin_forge")
	ValleyErrands.planted_all_at_once = false
	_ok("ER7", dumb.is_empty() and his.is_empty() and not both.is_empty() and Reader.shared("Say that the captain has sent for it", "Get back the whistle") == 0,
		"every row says what it is about, and one thing at a time; planted: he asks for his rose while one has come for the whistle", [dumb, his.get("id", ""), both.get("id", "")])
	s = _world()
	book = s.quest_board.errand_book()

	var ended := 0
	var wrong: Array = []
	var told := 0
	var sent := 0
	var silent: Array = []
	for which in 2:
		if which == 1:
			s = _world()
			book = s.quest_board.errand_book()
		s.surfaces.credit_coin(0, 200)
		for r: Dictionary in book.asked_rows():
			var id := String(r["id"])
			var w: Dictionary = r["ways"][which]
			var had := s.surfaces.coin_of(0)
			var asked := String(book.asks(0, String(r["giver"])).get("id", ""))
			var took := book.take_asked(0, id)
			if r.has("step"):
				if not book.sayings(0, String(w["at"])).is_empty() and String(w["at"]) != String(r["step"]["at"]):
					wrong.append([id, "told before he asked"])
				book.say(0, String(r["step"]["at"]), id + ":step")
			var res := book.say(0, String(w["at"]), "%s:%s" % [id, w["id"]])
			var e := s.quest_log.get_entry(0, ValleyErrands.quest_id_of(id))
			var by := int(w.get("pay", 0)) - int(w.get("cost", 0))
			if asked != id or not took or not bool(res["ok"]) or String(e.get("status", "")) != "completed" or s.surfaces.coin_of(0) != had + by or not book.asks(0, String(r["giver"])).is_empty():
				wrong.append([id, w["id"], asked, took, res, e.get("status", ""), s.surfaces.coin_of(0) - had])
			ended += 1
		s.deeds.advance_days(1)
		var early := book.sequel(0, "")
		s.deeds.advance_days(2)
		var i := 0
		for r: Dictionary in book.asked_rows():
			var a: Dictionary = r["ways"][which]["after"]
			i += 1
			if i % 2 == 0:
				continue                              # the others he never goes to see
			var had2 := s.surfaces.coin_of(0)
			var got := {}
			for turn in 3:                            # one person may have more than one thing to tell
				var x := book.sequel(0, String(a["who"]))
				if String(x.get("id", "")) == String(r["id"]):
					got = x
					break
			if String(got.get("text", "")) == book.named(String(a["text"])) and s.surfaces.coin_of(0) >= had2 + int(a.get("pay", 0)):
				told += 1
			elif not bool(book.asked_state(0, String(r["id"]))["told"]):
				silent.append(r["id"])
		for d in 12:
			s.deeds.advance_days(1)
		var words: Array = TownMatters.of(s).news.get("0", [])
		sent += words.filter(func(n: Dictionary) -> bool: return String(n["kind"]) == "word").size()
		for r: Dictionary in book.asked_rows():
			if not bool(book.asked_state(0, String(r["id"]))["told"]):
				silent.append(r["id"])
		if not early.is_empty():
			silent.append("told too early")
	_ok("ER2", ended == 20 and wrong.is_empty(), "both ends of all ten, played", wrong)
	_ok("ER3", told >= 6 and sent >= 8 and silent.is_empty(), "what came of it is told by them or sent after him, once", ["told", told, "sent", sent, silent])

	s = _world()
	book = s.quest_board.errand_book()
	var in_hand: Array = []
	for r: Dictionary in book.asked_rows():
		if not book.asks(0, String(r["giver"])).is_empty():
			book.take_asked(0, String(r["id"]))
			in_hand.append(String(r["id"]))
	var d := ValleyPeopleSave.capture_board(s.quest_board)
	var was := s.quest_board.asked_state.duplicate(true)
	s.quest_board.asked_state = {}
	ValleyPeopleSave.restore_board(s.quest_board, d)
	_ok("ER5", s.quest_board.asked_state == was and was.size() == 3, "saved and read back", was)
	var days0 := int(s.quest_log.get_entry(0, ValleyErrands.quest_id_of(in_hand[0]))["days_remaining"])
	s.deeds.advance_days(2)
	var days2 := int(s.quest_log.get_entry(0, ValleyErrands.quest_id_of(in_hand[0]))["days_remaining"])
	for k in 9:
		s.deeds.advance_days(1)
	var st := in_hand.map(func(id: String) -> String: return String(s.quest_log.get_entry(0, ValleyErrands.quest_id_of(id))["status"]))
	_ok("ER4", in_hand.size() == 3 and days2 < days0 and st == ["failed", "failed", "failed"] and book.sayings(0, "rowan_ash").is_empty(), "three at a time; left too long they are over", [in_hand, days0, days2, st])
	# ER6: a mod pack's notice for the board, which names no giver
	var pack := {"id": "errand_of_a_pack", "goal": {"kind": "bring"}, "reward": {}}
	book.rows()
	book._rows.append(pack)
	var smith := book._giver_rows("orin_forge")
	ValleyErrands.planted_nobodys = true
	var before := book._giver_rows("orin_forge")
	ValleyErrands.planted_nobodys = false
	_ok("ER6", not (pack in smith) and book.offer_of(0, "orin_forge").get("quest_id", "") != ValleyErrands.quest_id_of("errand_of_a_pack") and pack in before, "a notice without a giver is nobody's own work; planted: it was the smith's", [smith.size(), before.size()])
	print("ERRANDS: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)
