extends SceneTree
## Cloud MQ (QA AUDIT_17, 2): no card says a kind's name or a stamp of the calendar ("Y80 M02 — Shortage failed in Elarthas").
##   CW1  every kind of trouble by every end, with the Chronicle's own line as its cause: what the journal tells (PlayerQuestLog.told, which the
##        card on the screen shows), its note and its cause are sentences; in both themes
##   CW2  planted: the Chronicle's line as it was is found
##   CW3  in the game's code only the pages of the Chronicle itself write a line with its stamp
##   godot --headless --path game --script res://tests/ui/test_card_words.gd   (seconds; exit = failures)

const Scan := preload("res://tests/ui/player_text_scan.gd")
const KINDS := ["shortage", "threat", "caravan_missing", "feud", "debt", "missing_person", "famine"]
const STATES := ["failed", "moot", "resolved"]
## Who may print the Chronicle's lines with their stamp: its own book, the watch mode and the journal's list of causes under a closed matter.
const ITS_OWN := ["core/chronicle_format.gd", "scenes/menu/menu_format.gd", "scenes/menu/watch_mode.gd", "ui/worldline_view.gd", "ui/screens/journal_screen.gd", "quests/quest_director.gd"]

var fails := 0
var n := 0


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	n += 1
	fails += int(not ok)
	print("%s %s -- %s" % ["PASS" if ok else "FAIL", what, str(detail).left(900)])


func _initialize() -> void:
	var now := _all()
	_check(now.is_empty(), "CW1 every kind, every end: a sentence on the card and in the journal", now)
	QuestDirector.planted_log_lines = true
	var then := _all()
	QuestDirector.planted_log_lines = false
	_check(then.size() >= KINDS.size(), "CW2 planted: the Chronicle's own line is found", then.slice(0, 3))
	var who: Array = []
	_files("res://", who)
	_check(who.is_empty(), "CW3 nobody else prints a line of the Chronicle with its stamp", who)
	print("CARD WORDS: %d/%d passed" % [n - fails, n])
	quit(fails)


## Every [where, text] that is no sentence.
func _all() -> Array:
	var bad: Array = []
	for kind: String in KINDS:
		for state: String in STATES:
			for chain: Array in [["Y80 M02  SITUATION %s %s in Elarthas" % [kind, state], "Y80 M01  SITUATION %s opens in Elarthas" % kind],
					["Y80 M02  SITUATION %s %s in Elarthas" % [kind, state], "Y79 M11  DEED      burned the granary of Elarthas (strike 1)"], []]:
				var cause := QuestDirector._extract_cause_summary(chain, state, kind, "Elarthas")
				var ql := PlayerQuestLog.new()
				var told: Array = []
				ql.told.connect(func(_s: int, what: StringName, _e: Dictionary, text: String) -> void: told.append([String(what), text]))
				ql.accept_quest(0, {"quest_id": "q_1", "state": "active", "quest_kind": "situation", "situation_kind": kind, "settlement_id": 7, "giver_name": "Ada Reed",
					"surfaces": {"title": "Bread for Elarthas", "objective": "Bring bread."}, "clock": {"days_remaining": 3, "clock_kind": "standard"}}, 0)
				ql.record_transition_for_subscribers("q_1", state, 10, cause, "", chain, false)
				var e := ql.get_entry(0, "q_1")
				var ends: Array = told.filter(func(t: Array) -> bool: return t[0] != "begun")
				if ends.is_empty():
					bad.append([kind, state, "nothing was told"])
				for t: String in ends.map(func(x: Array) -> String: return x[1]) + [cause, String(e.get("outcome_note", "")), String(e.get("moot_cause", ""))]:
					var w := _wrong(t)
					if w != "":
						bad.append([kind, state, w, t])
	return bad


func _wrong(t: String) -> String:
	if t == "":
		return ""
	var b := Scan.bad_word(t)
	if b != "":
		return b
	for p: String in ["^\\[", "\\bM\\d\\d\\b", "(?i)\\b(?:organically|player|intervention)\\b", "(?i)\\b(?:shortage|threat|feud|debt|famine|person|missing) (?:failed|moot|resolved|opens)\\b", "%"]:
		var m := RegEx.create_from_string(p).search(t)
		if m != null:
			return m.get_string()
	return "" if t.right(1) in [".", "!", "?", "\""] else "no end: " + t.right(12)


func _files(dir: String, out: Array) -> void:
	for d: String in DirAccess.get_directories_at(dir):
		if not d.begins_with(".") and d != "tests" and d != "tools":
			_files(dir.path_join(d), out)
	for f: String in DirAccess.get_files_at(dir):
		var rel := dir.path_join(f).trim_prefix("res://").trim_prefix("/")
		if f.ends_with(".gd") and not rel in ITS_OWN and FileAccess.get_file_as_string(dir.path_join(f)).contains("format_why_line("):
			out.append(rel)
