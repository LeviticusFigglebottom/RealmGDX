extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/region/tests/test_second_mouths.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var by := {}
	for a: String in OS.get_cmdline_user_args():
		var d := JC.lay(int(a.get_slice(":", 1)), a.get_slice(":", 0), 5)
		var has := {}
		for r: Dictionary in d.second_mouths:
			has[r["site"]] = r["kind"]
		for e: Dictionary in d.entrances:
			var row: Array = by.get_or_add(e["below"], [0, 0, T.SM.BELOW.get(e["below"], "-")])
			row[0] += 1
			row[1] += int(has.has(e["plan_site"]))
		print("OUT ", a, " mouths ", d.entrances.size(), " rows ", has.size(), " faults ", T.faults(d))
	for k: String in by:
		print("TOTAL m ", k, " ", by[k][2], " mouths ", by[k][0], " found ", by[k][1])
	quit(0)
