extends SceneTree
## Cloud W (spec G067): outlaws on a town's road turn the carts away, people say so, and it can be undone. The live
## Chronicle under a session, the player's own raids as the outlaws; the year-long count is chronicle caravan_delay [6].
##   FR1  enough raids on the carts bound for a town: its road_danger rises, and the word goes round, naming the town and
##        where the carts go instead
##   FR2  in the two months after, fewer carts set out for it than in the two before
##   FR3  left in peace, the road grows quiet again within the year, and that is told too
##   FR4  planted: a word that names a town whose road is safe is caught
##   godot --headless --path game --script res://tests/w_travel/test_w_feared_roads.gd   (exit 0 = all pass)

var _failed := 0
var s: ValleySession
var news: ValleyEconomyNews


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(500)])


func _danger(sid: int) -> float:
	for t: Dictionary in s.chronicle.call(&"get_settlements"):
		if int(t.id) == sid:
			return float(t.get("road_danger", -1.0))
	return -1.0


## Is `txt` true: does it name a town of the valley whose road is feared?
func _true_word(txt: String) -> bool:
	for sid: int in news.valley_ids():
		if txt.contains("road to %s now" % s.settlement_name(sid)):
			return _danger(sid) >= ValleyEconomyNews.FEARED_AT
	return false


## Carts that set out for `sid` over `days` days; `raid`: the player falls on each.
func _days(sid: int, days: int, raid: bool, told: Array) -> int:
	var seen := {}
	for _d in days:
		s.chronicle.call(&"advance_days", 1)
		told.append_array(news.tell_feared_roads())
		for c: Dictionary in s.chronicle.call(&"get_active_caravans"):
			var id := int(c.get("caravan_id", c.get("id", 0)))
			if int(c.get("destination", 0)) != sid or seen.has("%d|%d" % [id, int(c.get("depart_tick", c.get("depart", 0)))]):
				continue
			seen["%d|%d" % [id, int(c.get("depart_tick", c.get("depart", 0)))]] = true
			if raid:
				s.quest_director.deed_raid_caravan(s.chronicle, 0, id)
	return seen.size()


func _run() -> void:
	s = ValleySession.new()
	var r: Dictionary = s.boot({"preset": "old_empire", "seed": 5, "jump_in_year": 5, "player_slots": [0]})
	news = ValleyEconomyNews.new(s)
	news.tell_feared_roads()
	var n := {}
	for _d in 20:
		s.chronicle.call(&"advance_days", 1)
		for c: Dictionary in s.chronicle.call(&"get_active_caravans"):
			if int(c.get("destination", 0)) in news.valley_ids():
				n[int(c.destination)] = int(n.get(int(c.destination), 0)) + 1
	var town := 0
	for k: int in n:
		if _danger(k) <= ValleyEconomyNews.SAFE_AT and (town == 0 or int(n[k]) > int(n[town])):      # a quiet road, much used
			town = k
	var told: Array = []
	var before := _days(town, 60, false, told)
	var told_calm := told.duplicate()
	told.clear()
	var d0 := _danger(town)
	var raids := 0
	for _m in 6:
		raids += _days(town, 20, true, told)
		if _danger(town) >= ValleyEconomyNews.FEARED_AT:
			break
	told.append_array(news.tell_feared_roads())
	var d1 := _danger(town)
	var word := ""
	for t: String in told:
		if t.contains("road to %s now" % s.settlement_name(town)):
			word = t
	_ok("FR1", bool(r.get("ok", false)) and town != 0 and d0 < ValleyEconomyNews.FEARED_AT and d1 >= ValleyEconomyNews.FEARED_AT and word.contains("instead") and _true_word(word),
		"raids make a road feared, and it is told", ["%.2f -> %.2f after %d raids" % [d0, d1, raids], word, told_calm, news.carters_fear()])
	var after_told: Array = []
	var after := _days(town, 60, false, after_told)
	_ok("FR2", before >= 4 and after < before, "fewer carts set out for it", "%d -> %d" % [before, after])
	_days(town, 300, false, after_told)
	_ok("FR3", _danger(town) <= ValleyEconomyNews.SAFE_AT and after_told.any(func(t: String) -> bool: return t.contains("running to %s again" % s.settlement_name(town))),
		"left in peace it heals, and that is told", ["%.2f" % _danger(town), after_told])
	_ok("FR4", not _true_word(news.feared_text(town, true, 0)), "PLANTED FAULT: a word about a safe road is caught")
	print("W_FEARED_ROADS: %d failed" % _failed)
	quit(_failed)
