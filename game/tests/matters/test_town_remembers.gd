extends SceneTree
## Cloud MQ (SPEC_LEDGER G131, G026): errands he left, and what the Flagon sings.
##   TR1  a notice he took is settled by others or runs out: a word of it waits for him, with what came of it (PleaBook.look_back), and
##        the town's runner has not the same to say; planted: one he finished himself brings nobody
##   TR2  two worlds, two songs, each on an event found in that world's Chronicle; the same all season, another the next
##   godot --headless --path game --script res://tests/matters/test_town_remembers.gd

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(1100)])


func _initialize() -> void:
	var told: Array = []
	var took := 0
	var songs: Array = []
	var found := 0
	var next: Array = []
	var by_him := 0
	var twice := 0
	for sd: int in [11, 13]:
		var s := ValleySession.new()
		s.boot({"seed": sd, "preset": "old_empire", "player_slots": [0], "opening_start": true, "config_overrides": {"politics.model": "living", "economy.model": "living"}})
		var t := TownMatters.of(s)
		var book := PleaBook.of(s)
		for q: Dictionary in s.quest_director.get_quests_by_state("active"):
			if bool(s.quest_board.accept(0, String(q["quest_id"])).get("ok", false)):
				took += 1
				book.begin(0, q, ValleyPleas._ctx_of(s, q, int(s.chronicle.call(&"get_tick")) / 1440))
				book.saw(0, String(q["quest_id"]))
		var day := int(s.chronicle.call(&"get_tick")) / 1440
		var song := ValleyStories.season_song(s, day)
		songs.append(song)
		var line := song.split("\n")[1].trim_suffix(".") if song.contains("\n") else "-"
		for ev: Dictionary in s.chronicle.call(&"events_since", 0, 0.3, false):
			if PeopleTies.news_words(String(ev.get("text", ""))).to_lower() == line.to_lower() and int(ev["tick"]) / 1440 >= day - 365 - 28:
				found += 1
				break
		if sd == 11:
			var q2: Dictionary = s.quest_director.get_quests_by_state("active")[0]
			var mine := q2.duplicate(true)
			mine.merge({"player_linked": true, "state": "resolved"}, true)
			var other := PleaBook.new()
			other.saw(0, String(mine["quest_id"]))
			other.look_back(0, mine, day)
			by_him = (other.left_of(0)["words"] as Array).size()
		for d in 12:
			s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 1440)
			s.sync_all()
			for qid: String in (book.left_of(0)["seen"] as Dictionary).keys():
				book.look_back(0, s.quest_director.get_quest(qid), day + d + 1)
		for n: Dictionary in book.left_of(0)["words"]:
			told.append(String(n["text"]))
		twice += (t.news.get("0", []) as Array).size()
		s.chronicle.call(&"run_to_tick", ((day / 28 + 1) * 28 + 1) * 1440)
		next.append([ValleyStories.season_song(s, day / 28 * 28 + 27) == song, ValleyStories.season_song(s, day / 28 * 28 + 28) != song])
		s.release()
	_ok("TR1", took >= 2 and told.size() == took and told.all(func(x: String) -> bool: return x.length() > 40 and not x.contains("{") and not x.contains("rganically") and not x.contains("You did that") and not x.contains("Y2")) and by_him == 0 and twice == 0, "who left an errand hears how it ended", [took, told, by_him, twice])
	_ok("TR2", songs.size() == 2 and songs[0] != songs[1] and found == 2 and next.all(func(r: Array) -> bool: return r[0] and r[1]), "a song a season on something that happened in this very world", [songs, found, next])
	print("TOWN REMEMBERS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
