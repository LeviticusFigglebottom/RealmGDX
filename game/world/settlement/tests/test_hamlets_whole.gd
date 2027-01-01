extends SceneTree
## Hamlets are whole: in the wide countries of many seeds and climates no house stands outside its settlement's outline, and the
## audit finds nothing wrong with any place (ways, gates, slopes, squares, houses in each other); whatever stands there is made by somebody.
##   godot --headless --path game --script res://world/settlement/tests/test_hamlets_whole.gd -- [seeds=1,2,4,5,6] [climates=temperate,frozen,hot]

const D := preload("res://world/region/region_design.gd")
const Towns := preload("res://world/settlement/tests/test_towns_whole.gd")

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	fails += 0 if ok else 1


func _run() -> void:
	var seeds: Array = [1, 2, 4, 5, 6]
	var climates: Array = ["temperate", "frozen", "hot"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(",")).map(func(x: String) -> int: return int(x))
		elif a.begins_with("climates="):
			climates = Array(a.trim_prefix("climates=").split(","))
	var land := ValleyLandscapeBuilder.new()
	land.prepare(1)
	var places := 0
	var homes := 0
	var out: Array = []
	var faults: Array = []
	for sv: int in seeds:
		for cl: String in climates:
			var d := D.new()
			d.setup(land, sv, D.make_plan(sv, [], 0, {} if cl == "temperate" else {"world.climate": cl}), true)
			for rec: Dictionary in d.settlement_recs:
				places += 1
				for b: Dictionary in rec["buildings"]:
					if String(b["role"]) != "home":
						continue
					homes += 1
					if String(b.get("district", "")) == "outside":
						out.append("%d %s %s" % [sv, cl, b["id"]])
				for f: Variant in SettlementAudit.faults(d, rec) + Towns.unmade(d, rec):
					faults.append("%d %s %s: %s" % [sv, cl, rec["hamlet_id"], f])
	_ok(places >= seeds.size() * climates.size() and homes > places, "%d places with %d homes, seeds %s, climates %s" % [places, homes, seeds, climates])
	_ok(out.is_empty(), "no home stands outside its place's outline %s" % [out.slice(0, 12)])
	_ok(faults.is_empty(), "the audit finds no fault in any of them %s" % [faults.slice(0, 12)])
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
