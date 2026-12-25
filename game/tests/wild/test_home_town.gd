extends SceneTree
## Cloud Y: the town at the middle of the country stays that one when he is in another. The session's active settlement is the town he was
## last in; the valley's own places, their news and the hearsay were reckoned by it, so that a visit laid them anew (25 December).
##   HT1  the valley's own town and its places are the same before and after he has been in each other town
##   HT2  planted: reckoned by the town he is in, as it was, the sites the plan asks for are other ones in some town
## Run: godot --headless --path game --script res://tests/wild/test_home_town.gd

var checks := 0
var fails := 0


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var moved: Array = []
	var asked := 0
	var other := 0
	for sd: int in [5, 11]:
		var s := ValleySession.new()
		s.boot({"preset": "old_empire", "seed": sd, "jump_in_year": 0, "player_slots": [0]})
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(int(s.home_land_seed))
		var home := ValleyPlaces.home_sid(s)
		var lay := str(ValleyPlaces.new().layout(bel, s))
		var near := func(sid: int) -> String:
			return str((s.chronicle.call(&"get_sites", "") as Array).filter(func(r: Dictionary) -> bool: return int(r.get("near", 0)) == sid).map(func(r: Dictionary) -> String: return str(r.get("id", r.get("name", "")))))
		for h: Dictionary in s.valley_map.hamlets:
			s.active_settlement_id = int(h["settlement_id"])
			asked += 1
			if ValleyPlaces.home_sid(s) != home or str(ValleyPlaces.new().layout(bel, s)) != lay:
				moved.append("%d: in %s" % [sd, h["name"]])
			other += int(near.call(int(h["settlement_id"])) != near.call(home))
	_gate("HT1", asked >= 6 and moved.is_empty(), "the valley's own places stay whichever town he is in", "%d towns, %s" % [asked, moved])
	_gate("HT2", other > 0, "planted: by the town he is in the plan would ask for other sites", "%d of %d towns" % [other, asked])
	print("test_home_town: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
