extends SceneTree
## What the valley asks many times a second is worked out once and never told wrong.
##   FA1  the saddle: with every piece of gear fitted, taken off and fitted again the answer is the gear's own (MountGear.stats)
##   FA2  the gear's rules read anew (a mod, a setting) are believed at once
##   FA3  the props ask the carts only when one is raided or waits for its caravan; a raid is seen at the next look
## Planted (-- --planted): the saddle keeps its first answer; FA1 must fail.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_frame_asks.gd

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	_fails += int(not ok)


func _run() -> void:
	var planted := "--planted" in OS.get_cmdline_user_args()
	var sd := ValleySaddle.new()
	var sets: Array[Dictionary] = [{}]
	for s_v: Variant in MountGear.slots():
		for id: String in MountGear.slot_items(String(s_v)):
			sets.append({String(s_v): id})
	sets.append_array(sets.duplicate(true))
	var wrong: Array[String] = []
	var fight := 0
	for f: Dictionary in sets:
		sd.fitted[0] = f
		if planted and sd._fights.has(0):
			sd._fights[0][0] = f.hash()
		var want := bool(MountGear.stats(f)["saddle_combat"])
		fight += int(want)
		if sd.can_fight(0) != want or sd.can_fight(0) != want:
			wrong.append(str(f))
	_check(wrong.is_empty() and fight > 0 and fight < sets.size(), "FA1 %d sets of gear, %d fight; told wrong: %s" % [sets.size(), fight, wrong])
	sd.fitted[0] = {}
	var before := sd.can_fight(0)
	AiData.clear_cache()
	var stock := MountGear.stock("saddle")
	(MountGear.items()[stock] as Dictionary)["saddle_combat"] = true
	_check(not before and sd.can_fight(0), "FA2 the stock saddle fights once the rules say so (before %s, after %s)" % [before, sd.can_fight(0)])
	AiData.clear_cache()
	sd.free()

	var cv := ValleyCaravanParties.new()
	cv.roster_provider = func() -> Array: return [{"id": 3, "type": "cart"}, {"id": 4, "type": "walker"}, {"id": 5, "type": "cart"}]
	var said: Array[bool] = [cv.raid_or_unbound()]
	cv.parties()
	said.append(cv.raid_or_unbound())
	cv._st(5)["status"] = "raided"
	said.append(cv.raid_or_unbound())
	cv._st(5)["status"] = "on_road"
	cv._st(4)["status"] = "raided"
	said.append(cv.raid_or_unbound())
	_check(said == ([true, false, true, false] as Array[bool]), "FA3 not bound, bound, one raided, only a walker marked: %s" % [said])
	print("FRAME ASKS: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	quit(_fails)
