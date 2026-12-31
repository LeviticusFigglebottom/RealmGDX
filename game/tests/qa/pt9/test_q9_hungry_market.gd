extends SceneTree
## QA AUDIT_8 section 10: a town that hungers sends its stall keepers to the bread queue with everybody else (town_acts in
## data/ai/belorgard_residents.json). On seed 7 it took all five, and Marta's errand ("Buy at the market") stood still from half
## past seven to a quarter to one. By the schedule alone, no world is made: many seeds, the people's own draws.
##   QH1  a town with hunger and famine keeps a stall in every quarter hour from 08:15 to 11:45, on every seed   RED on 8e62a8a1b
##   QH2  a town with hunger alone does                                                                           RED on 8e62a8a1b
##   QH3  the control: a town that feels nothing does
##   QH4  the control: hunger is still seen: somebody queues at the granary on every seed
## Run: godot --headless --path game --script res://tests/qa/pt9/test_q9_hungry_market.gd [-- seeds=200]
const STALL := ["stall_front", "closing_stall"]
var fails := 0


func _initialize() -> void:
	var n := 200
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seeds="):
			n = int(s.trim_prefix("seeds="))
	var bare := {"QH1": [], "QH2": [], "QH3": []}      # seeds with a whole quarter hour and nobody at a stall
	var whole := {"QH1": 0, "QH2": 0, "QH3": 0}        # ... with nobody in any of them
	var no_queue := 0
	for sd in range(1, n + 1):
		var t := ResidentScheduleTable.new(sd, true)
		for c: Array in [["QH1", ["hunger", "famine"]], ["QH2", ["hunger"]], ["QH3", []]]:
			t.town_reasons = c[1]
			var empty := 0
			var looks := 0
			var queue := 0
			for m in range(8 * 60 + 15, 11 * 60 + 46, 15):
				looks += 1
				var kept := 0
				for p: Dictionary in t.people:
					var act := String(t.at_person(p, m).get("activity", ""))
					kept += int(act in STALL)
					queue += int(act == "queuing")
				empty += int(kept == 0)
			if empty > 0:
				(bare[c[0]] as Array).append(sd)
			whole[c[0]] += int(empty == looks)
			if c[0] == "QH1" and queue == 0:
				no_queue += 1
	var say := {"QH1": "hunger and famine", "QH2": "hunger alone", "QH3": "nothing amiss (the control)"}
	for id: String in say:
		_ok(id, (bare[id] as Array).is_empty(), "%s: a stall is kept all morning" % say[id], "%d of %d seeds have a quarter hour with nobody, %d the whole morning; the first: %s" % [bare[id].size(), n, whole[id], str(bare[id].slice(0, 12))])
	_ok("QH4", no_queue == 0, "hunger is still to be seen at the granary (the control)", "%d of %d seeds without a queue" % [no_queue, n])
	print("Q9 HUNGRY MARKET: %s" % ("PASS" if fails == 0 else "FAIL"))
	quit(1 if fails > 0 else 0)


func _ok(id: String, ok: bool, what: String, d: String) -> void:
	fails += int(not ok)
	print("%s %s %s -- %s" % ["PASS" if ok else "FAIL", id, what, d])
