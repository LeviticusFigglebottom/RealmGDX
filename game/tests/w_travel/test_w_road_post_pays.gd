extends "res://tests/w_travel/probe_w_road_post.gd"
## Cloud W: following the road post is a living and no fortune, whichever people he begins with (docs/cloud/w/ROAD_POST.md; PR's month of
## 30 December: 96 to 242 copper a road day in Free Cities, seed 2). New Journey's own worlds on the seeds its cards offer, ten days each,
## by the game's own words and prices; no valley (test_w_trading_days_live plays it by keys).
##   RP1  who does what the post says clears at most ERRAND a day on the mean, after bed and board, in each of the six
##   RP2  the home's board: a good that near land gives cheaply stands nowhere at the ceiling, and bread in want still may
##   RPp  planted "far" (the home knows nothing of its neighbours): Free Cities is over ERRAND again
##   godot --headless --path game --script res://tests/w_travel/test_w_road_post_pays.gd   (exit = failures)
const ERRAND := 75

var _bad := 0


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_bad += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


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
	_ok("RPp", float(was["clear"]) > ERRAND, "planted: the home knows nothing of its neighbours", was)
	print("W_ROAD_POST: %d failed" % _bad)
	quit(_bad)
