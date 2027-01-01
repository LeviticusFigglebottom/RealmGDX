extends "res://scenes/valley/n/tests/test_n_family_unit.gd"
## Lane N: what the Household page may read (ValleyHousehold.household, docs/cloud/n/reach/household.md). The Living Valley spawned directly; the
## sim is set up through the bus and the family's records. No time passes between a deed and the reading of it.
##   HP1 NOBODY   nothing at all until he has courted somebody
##   HP2 SUITOR   whom he courts, with a place of custom for the hour; the wedding with its place once the answer is yes
##   HP3 HOUSE    husband or wife and child, each at home at seven in the evening, elsewhere or at work by day
##   HP4 READS    sixty readings leave the records, the purse, the notices and the scene as they were
##   HP5 UNTOLD   an illness and a death he has not heard of: well, and at the usual place; told: ill, then dead, with day, words and the burial
##   HP6 OLD      a save from before (no since_day, no gen, no ill) reads without a word lost
## Planted: N_HOUSEHOLD_PLANT=blabs: HP5 red
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_household_page.gd


func _run() -> void:
	ValleyHousehold.planted = OS.get_environment("N_HOUSEHOLD_PLANT")
	var dir := ProjectSettings.globalize_path("user://n_household_page_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(2)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.autosave_root = dir
	lv.prefs_dir = dir
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(60)
	var slot := lv.local_slot
	var vf := ValleyFamily.of(lv)
	var hh := ValleyHousehold.of(lv)
	var s: Object = lv.session
	lv.session.deeds.ensure()
	_ok("HP1", "nothing before he has courted", ValleyHousehold.household(s, slot) == {} and ValleyHousehold.household(null, slot) == {})
	var a := lv.ai_director.residents.agent("orin_forge")
	var npc := ValleyTalk.of(lv)._person_for({"key": a.key, "name": a.speaker, "role": "", "age": a.age})
	vf._ensure_suitor(slot, npc)
	var one: Dictionary = ValleyHousehold.household(s, slot)["people"][0]
	(vf._live_state(slot)["suitors"][str(npc)] as Dictionary).merge({"approval": 95, "betrothed_day": vf.day()}, true)
	var wed: Dictionary = ValleyHousehold.household(s, slot)["wedding"]
	_ok("HP2", "whom he courts, and the wedding", one["rel"] == "suitor" and String(one["name"]).contains("Orin") and one["age"] == "grown" and String(one["habit"]["text"]) != "" and one["habit"]["pos"] is Vector3
		and int(wed["tick"]) > int(lv.session.chronicle.call(&"get_tick")) and wed["pos"] is Vector3 and String(wed["place"]).contains("green"), str([one, wed]))
	vf.submit(slot, &"family_marry", {"npc_id": npc})
	(vf._live_state(slot)["spouse"] as Dictionary).merge({"wed_day": vf.day() - 5, "key": "orin_forge", "town": 0, "talk_day": vf.day() - 3}, true)
	vf.submit(slot, &"family_welcome_child", {"child_name": "Wren"})
	var c: Dictionary = (vf._live_state(slot)["children"] as Array)[0]
	c["born_day"] = vf.day() - 9
	var day0 := vf.day() * 1440
	var forge: Dictionary = hh._habit(slot, "orin_forge", 0, day0 + 9 * 60, true, false)
	var supper: Dictionary = hh._habit(slot, "orin_forge", 0, day0 + 19 * 60, true, false)
	hh._keep_children(slot)
	var plays: Dictionary = hh._habit(slot, ValleyHousehold.child_key(slot, c), 0, day0 + 10 * 60, true, false, c)
	var b := ValleyHousehold.household(s, slot)
	_ok("HP3", "the house: at work, at supper, at play", forge["text"] == "at the forge" and supper["text"] == "at home" and plays["text"] == "by the well" and int(b["away_days"]) == 3 and (b["wedding"] as Dictionary).is_empty()
		and (b["people"] as Array).map(func(p: Dictionary) -> String: return "%s %s" % [p["rel"], p["age"]]) == ["spouse grown", "child a child"], str([forge, supper, plays, b]))
	var before := _all(lv, vf, slot)
	for _i in 60:
		ValleyHousehold.household(s, slot)
	_ok("HP4", "reading changes nothing", before == _all(lv, vf, slot))
	var live: Dictionary = vf._live_state(slot)["spouse"]
	live["ill"] = {"since": vf.day() - 1, "days": 6, "care": 0, "kind": "lungs", "sat": -1}
	var quiet: Dictionary = ValleyHousehold.household(s, slot)["people"][0]
	live["ill"]["told"] = true
	var loud: Dictionary = ValleyHousehold.household(s, slot)["people"][0]
	live.erase("ill")
	hh.die(slot, "lungs")
	var dead: Dictionary = ValleyHousehold.household(s, slot)["people"][0]
	var purse := vf.coin(slot)
	hh._tell_death(slot, hh.late(slot))
	var known: Dictionary = ValleyHousehold.household(s, slot)["people"][0]
	_ok("HP5", "unheard of it is not said, heard of it is", (quiet["ill"] as Dictionary).is_empty() and loud["ill"]["healer"] == false and String(loud["ill"]["text"]) != "" and loud["habit"]["text"] == "at home"
		and int(dead["ended_tick"]) == 0 and not (dead["habit"] as Dictionary).is_empty() and (dead["burial"] as Dictionary).is_empty()
		and int(known["ended_tick"]) == vf.day() * 1440 and String(known["ended"]).begins_with("Died of") and int(known["burial"]["tick"]) == (vf.day() + 1) * 1440 + 720 and known["burial"]["pos"] is Vector3
		and (known["habit"] as Dictionary).is_empty() and vf.coin(slot) >= purse + 40, str([quiet["ill"], loud["ill"], dead, known, vf.coin(slot) - purse]))
	var f := vf._family()
	for su: Dictionary in (vf._live_state(slot)["suitors"] as Dictionary).values():
		for k: String in ["since_day", "gen", "late", "betrothed_day"]:
			su.erase(k)
	vf._live_state(slot)["spouse"] = {"npc_id": npc, "name": "Orin Hartley", "married_day": 3, "approval": 90, "wed_day": 3, "key": "orin_forge"}
	(vf._live_state(slot)["children"][0] as Dictionary).erase("sex")
	var ok := bool(f.from_dict(slot, f.to_dict(slot))["ok"])
	var old := ValleyHousehold.household(s, slot)
	_ok("HP6", "a save from before is read whole", ok and (old["people"] as Array).size() == 2 and old["people"][0]["rel"] == "spouse" and int(old["people"][0]["since_tick"]) == 3 * 1440 and int(old["away_days"]) == 0, str(old))
	ValleyHousehold.planted = ""
	print("N_HOUSEHOLD_PAGE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	lv.queue_free()
	await _frames(4)
	quit(_failed)


func _all(lv: LivingValley, vf: ValleyFamily, slot: int) -> String:
	return str([vf._family().to_dict(slot), vf.coin(slot), lv.session.notice_feed.to_dict(slot) if lv.session.notice_feed.has_slot(slot) else {}, lv.find_children("*", "", true, false).size()])
