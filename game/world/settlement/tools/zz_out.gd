extends SceneTree
const JC := preload("res://world/settlement/tools/journey_country.gd")
const T := preload("res://world/region/tests/test_second_mouths.gd")
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var all := [0, 0, 0]
	for a: String in OS.get_cmdline_user_args():
		var d := JC.lay(int(a.get_slice(":", 1)), a.get_slice(":", 0), 5)
		var h := d.second_mouths.filter(func(r: Dictionary) -> bool: return r["kind"] == "hole").size()
		print("OUT ", a, " mouths ", d.entrances.size(), " hole ", h, " shaft ", d.second_mouths.size() - h, " faults ", T.faults(d))
		print("   ", d.second_mouths.slice(0, 2))
		all[0] += d.entrances.size()
		all[1] += h
		all[2] += d.second_mouths.size() - h
	print("TOTAL mouths, holes, shafts ", all)
	quit(0)
