extends SceneTree
## A load gives the notices back too (SP, 30 December, tools/gauges/results/depth.md): he saves, a notice gets its people, he loads, and
## the world comes to the same minute again. The board counted as read, and nobody ever stood there for it.
##   PL1  a notice hangs in the town and gets its people when the board is read
##   PL2  saved before that and loaded: at the same minute it gets them again, the same people
##   PL3  planted: with what was seen of the board kept over the load, it has nobody
##   godot --headless --path game --script res://tests/pleas/test_pleas_loaded.gd      (about three minutes)

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(900)])


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "pleasloaded", "old_empire", 11, "market_craft")
	var v: LivingValley = j.get("v")
	var vp := ValleyLife.of(v).provider("pleas") as ValleyPleas if v != null else null
	if vp == null:
		_ok("PL1", false, "New Journey boots", j.get("error", ""))
	else:
		for _d in 14:                          # until a notice with people of its own hangs there
			vp.sync(v)
			if not PleaBook.of(v.session).runs(0).is_empty():
				break
			ValleyOrientation.pass_minutes(v, 1440)
			for _f in 3:
				await process_frame
		var b := PleaBook.of(v.session)
		b.runs(0).clear()                      # the minute before anybody read it
		vp._board_sig = []
		var saved: Variant = v.action_quick_save()
		vp.sync(v)
		var first := _who(v)
		_ok("PL1", not first.is_empty(), "a notice has its people once the board is read", [first, saved])
		v.action_quick_load(true)
		var none := _who(v)
		vp = ValleyLife.of(v).provider("pleas") as ValleyPleas
		vp.sync(v)
		_ok("PL2", none.is_empty() and not first.is_empty() and _who(v) == first, "loaded, at the same minute, it has the same people", [none, _who(v)])
		ValleyPleas.planted_deaf_load = true
		b = PleaBook.of(v.session)
		b.runs(0).clear()
		vp._board_sig = []
		vp.sync(v)
		v.action_quick_load(true)
		vp.sync(v)
		_ok("PL3", _who(v).is_empty(), "planted: the board he left counts as read, and nobody comes", _who(v))
		ValleyPleas.planted_deaf_load = false
	await LJ.finish(self, j)
	print("PLEAS LOADED: %d failed" % _failed)
	quit(_failed)


## {quest id: the names of its people} of the slot's runs.
func _who(v: LivingValley) -> Dictionary:
	var out := {}
	var rs := PleaBook.of(v.session).runs(0)
	for q: String in rs:
		out[q] = (rs[q]["people"] as Dictionary).values().map(func(p: Dictionary) -> String: return String(p["name"]))
	return out
