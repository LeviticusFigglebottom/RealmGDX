extends "res://tests/w_travel/probe_w_road_post.gd"
## Cloud W: following the road post is a living and no fortune, whichever people he begins with (docs/cloud/w/ROAD_POST.md; PR's month of
## 30 December: 96 to 242 copper a road day in Free Cities, seed 2). New Journey's own worlds on the seeds its cards offer, ten days each,
## by the game's own words and prices; no valley (test_w_trading_days_live plays it by keys).
##   RP1  who does what the post says clears at most ERRAND a day on the mean, after bed and board, in each of the six
##   RP2  the home's board: a good that near land gives cheaply stands nowhere at the ceiling, and bread in want still may
##   RP3  a town under siege: the post says that, and names no load for it; planted: it names one, as before
##   RPp  planted "far" (the home knows nothing of its neighbours): the same ten days in Free Cities clear FAR more a day, and one day
##        brings three errands. Held against the cured run and not against ERRAND: how much the old fault pays hangs on where the towns
##        lie (85 to 96 on batch 10's country, 69 on batch 11's), that it pays much more does not.
##   godot --headless --path game --script res://tests/w_travel/test_w_road_post_pays.gd   (exit = failures)
const ERRAND := 75
const FAR := 30

## The journey's session, with an enemy before one town.
class Beset extends ValleySession:
	var town := 0

	func besieged(sid: int) -> bool:
		return sid == town


var _bad := 0


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_bad += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _besieged() -> void:
	go(home)
	var sid := 0
	for x: Dictionary in rt.destinations(SLOT):
		if rt.price_word(SLOT, int(x["settlement_id"])).contains("Worth carrying"):
			sid = int(x["settlement_id"])
	var free := s
	var foe := Beset.new()
	foe.town = sid
	for k: String in ["chronicle", "surfaces", "valley_map", "place_lands", "slot_locations", "active_settlement_id", "game_session", "world_seed"]:
		foe.set(k, free.get(k))
	host.session = foe
	var says := rt.price_word(SLOT, sid)
	ValleyRoadTravel.planted_deaf_post = true
	var was := rt.price_word(SLOT, sid)
	ValleyRoadTravel.planted_deaf_post = false
	host.session = free
	_ok("RP3", sid != 0 and says == ValleyRoadTravel.word("trip_siege_word") and was.contains("Worth carrying"),
		"the post sends nobody with a load to a town under siege", [says, "planted: " + was])


func _run() -> void:
	await _menu()
	var got := {}
	var high: Array = []
	for preset: String in (FirstSeeds.doc()["worlds"] as Dictionary):
		var sd := FirstSeeds.seed_for(preset)
		if not open(preset, sd):
			got[preset] = {"clear": 9999.0}
			continue
		for g: Dictionary in s.price_board(home)["goods"]:
			var id := String(g["theme_id"])
			if GOODS.has(StringName(id)) and not id in (LandWorth.cfg()["near_not"] as Array) and float(LandWorth._near[id]) <= 0.6 and float(g["index_ratio"]) >= 2.0:
				high.append([preset, id, g["index_ratio"]])
		got[preset] = play("post", 10)
		if preset == "free_cities":
			_besieged()
		shut()
	_ok("RP1", got.size() == 6 and got.values().all(func(r: Dictionary) -> bool: return float(r["clear"]) <= ERRAND),
		"the post's word is worth a good errand (%d) at most, for six peoples" % ERRAND, got)
	_ok("RP2", high.is_empty() and is_equal_approx(LandWorth.by_the_road("grain", 4.0), 4.0), "nothing a neighbour gives away is at twice its worth at home", high)
	LandWorth.planted_far = true
	var was := {"clear": 0.0}
	if open("free_cities", FirstSeeds.seed_for("free_cities")):
		was = play("post", 10)
		shut()
	LandWorth.planted_far = false
	var now: Dictionary = got.get("free_cities", {"clear": 9999.0})
	_ok("RPp", float(was["clear"]) > float(now["clear"]) + FAR and int(was.get("best", 0)) > ERRAND * 3, "planted: the home knows nothing of its neighbours", [was, "cured", now])
	print("W_ROAD_POST: %d failed" % _bad)
	quit(_bad)
