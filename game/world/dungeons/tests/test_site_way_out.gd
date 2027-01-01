extends SceneTree
## The way back out of a composed place (SiteComposer): no seed and no ground takes it from him.
##   WO1 in every place that stands in a journey (SiteMade.IDEAS) the document says where the stair to the daylight stands
##   WO2 on ten seeds and grounds it stands there, and he walks from it to every room of the first level and back to it
##   WO3 the barrow's hall has room for its lord's fight on each of them
##   P   planted: with the stair where a draw puts it, one of the ten has no way out
## godot --headless --path game --script res://world/dungeons/tests/test_site_way_out.gd [-- --quick]

const SiteMade := preload("res://world/dungeons/site/site_made.gd")
const GROUNDS := [[77, "moor"], [4242, "mixed_forest"], [911, "taiga"], [1, "moor"], [2, "taiga"], [3, "fen"], [4, "deepwood"], [5, "moor"], [6, "chalk_downs"], [7, "moor"]]

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ("" if c else " -- " + more))
	_good += int(c)
	_bad += int(not c)


## What is wrong with the first level of `id` on that ground, and where its stair stands.
func _look(id: String, g: Array) -> Dictionary:
	var p := SitePresetProof.plan_for(id, int(g[0]), String(g[1]))
	var b: Dictionary = SiteDungeonBuilder.build_level(p, 0)
	var at := Vector3i.ZERO
	for st: Dictionary in b.stair_links:
		if String(st.id) == "K00:up":
			at = ((st.lo as Vector3i) + (st.hi as Vector3i)) / 2 - (b.origin as Vector3i)
	return {plan = p, at = Vector2i(at.x, at.z), faults = SiteDungeonWalk.lint(b, p, 0, {keep_reach = true}).violations}


func _run() -> void:
	var grounds := GROUNDS.slice(0, 2) if OS.get_cmdline_user_args().has("--quick") else GROUNDS
	for idea: String in SiteMade.IDEAS:
		var id := SiteComposer.id_of(idea, int(SiteMade.IDEAS[idea]))
		var D := SitePreset.doc(id)
		var L: Dictionary = (D.levels as Array)[0]
		var said: Array = ((L.rooms as Dictionary)[String(L.entry)] as Dictionary).get("surface", [])
		_ok(said.size() == 2, "WO1 %s says where the stair to the daylight stands: %s" % [id, str(said)])
		var bad: Array = []
		var tight: Array = []
		for g: Array in grounds:
			var r := _look(id, g)
			if said.size() != 2 or (r.at as Vector2i).distance_squared_to(Vector2i(int(said[0]), int(said[1]))) > 9 or not (r.faults as Array).is_empty():
				bad.append([g, r.at, r.faults])
			if idea == "bearers_fire":
				var lv := int(((r.plan as Dictionary).mission.boss as Dictionary).level)
				var v: Array = DungeonSpace.check(SiteDungeonBuilder.build_level(r.plan, lv), r.plan, lv).get("violations", [])
				if not v.is_empty():
					tight.append([g, v])
		_ok(bad.is_empty(), "WO2 %s: on %d grounds it stands there, and the way in and out is walked" % [id, grounds.size()], str(bad).left(900))
		if idea == "bearers_fire":
			_ok(tight.is_empty(), "WO3 and its lord's hall has the room his fight wants on each", str(tight).left(600))
	SiteDungeonBuilder.planted_loose = true
	var loose := _look(SiteComposer.id_of("bearers_fire", 1), GROUNDS[0])
	SiteDungeonBuilder.planted_loose = false
	_ok((loose.faults as Array).any(func(x: String) -> bool: return x.contains("K00")), "P planted: a drawn place shuts the way out", str(loose))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)
