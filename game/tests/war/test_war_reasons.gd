extends SceneTree
## Cloud U (SPEC_LEDGER V155, S06): a war says why. Fast, no walking: ten worlds of two presets grown as the Chronicle grows them;
## every war of every realm is read as its ruler would read it (Chronicle.war_terms), and the herald's words are made of it.
##   godot --headless --path game --script res://tests/war/test_war_reasons.gd
## Planted faults (by hand, reverted): one temper's line used for all -> TEMPER; the grievance left out of the row -> REASON, KINDS.

var _fails := 0
var _checks := 0


func _initialize() -> void:
	print("== why a war was declared ==")
	var wars := 0
	var named := 0
	var empty := 0
	var kinds := {}
	var said := {}
	for preset: String in ["old_empire", "shattered_provinces"]:
		for sd in range(1, 6):
			var ch: Object = ClassDB.instantiate("Chronicle")
			ch.call(&"set_threads", 2)
			ch.call(&"create_with", DataRoot.preset_path(preset), sd, DataRoot.schema_path(), {"politics.model": "living"})
			var steps: Array[int] = [100]          # the founding first: young realms quarrel over little
			for _i in 20:                       # then every second year: a war of a rarer cause is over in three or four
				steps.append(2)
			for years: int in steps:
				ch.call(&"run_years", years)
				for r: Dictionary in ch.call(&"get_realms"):
					if not bool(r.get("alive", false)) or int(r.get("leader", 0)) == 0:
						continue
					for w: Dictionary in ch.call(&"war_terms", int(r.leader)):
						wars += 1
						var line := ValleyWarCampaign.why_war(w)
						if line == "" or line.contains("%") or line.contains("why."):
							empty += 1
							if empty < 4:
								print("  empty: %s <- %s" % [line, str(w).left(300)])
						if w.has("why_kind"):
							named += 1
						kinds[int(w.get("why_kind", 0))] = true
						if not said.has(String(w.get("why_temper", ""))):
							said[String(w.get("why_temper", ""))] = line
	_ok("REASON", "every war has its reason in plain words, and most name a wrong that was done", wars >= 40 and empty == 0 and named * 10 >= wars * 7, "%d wars, %d name a cause, %d without words" % [wars, named, empty])
	_ok("KINDS", "the reasons are of several kinds", kinds.size() >= 4, str(kinds.keys()))
	_ok("TEMPER", "rulers of different temper are spoken of differently", said.size() >= 4, str(said.keys()))
	# The same act by a greedy and by a pious ruler.
	var row := {"why_ruler": "Aldis of Holm", "why_kind": 9, "why_town": "Holm", "why_temper": "greedy"}
	var pious := row.duplicate()
	pious["why_temper"] = "pious"
	_ok("TEMPER", "a greedy and a pious ruler give different reasons for the same act", ValleyWarCampaign.why_war(row) != ValleyWarCampaign.why_war(pious) and ValleyWarCampaign.why_war(row).contains("Aldis"), ValleyWarCampaign.why_war(row) + " | " + ValleyWarCampaign.why_war(pious))
	for t: String in said:
		print("  %s: %s" % [t, said[t]])
	print("war_reasons: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _ok(gate: String, what: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if ok else "FAIL", gate, what, "  (%s)" % detail if detail != "" else ""])
