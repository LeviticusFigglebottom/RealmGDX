extends SceneTree
## The dressing's rule (SettlementDress.audit) over many countries: 12 seeds in three climates, every settlement of each.
## (test_settlement_dress holds the rule's own planted faults, on three seeds.)
## SEEDS=1,2 asks others.
##
## Run: godot --headless --path game --script res://world/settlement/dress/tests/test_dress_countries.gd

const D := preload("res://world/region/region_design.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds: Array = Array(OS.get_environment("SEEDS").split(",", false)).map(func(x: String) -> int: return int(x)) if OS.get_environment("SEEDS") != "" else range(1, 13)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var bad := 0
	var towns := 0
	for sv: int in seeds:
		for cl: String in ["", "frozen", "hot"]:
			var d := D.new()
			d.setup(bel, sv, D.make_plan(sv, [], 0, {} if cl == "" else {"world.climate": cl}), true)
			var a := SettlementDress.audit(d)
			bad += a.size()
			towns += d.settlement_recs.size()
			print("%s seed %d %s: %d breaches in %d settlements %s" % ["ok  " if a.is_empty() else "FAIL", sv, cl, a.size(), d.settlement_recs.size(), a.slice(0, 6)])
	var good := bad == 0 and towns >= seeds.size() * 3
	print("SUMMARY %s (%d breaches in %d settlements of %d countries)" % ["PASS" if good else "FAILED", bad, towns, seeds.size() * 3])
	quit(0 if good else 1)
