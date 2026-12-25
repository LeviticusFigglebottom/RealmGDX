extends SceneTree
## Cloud PR gate: the barrow under the hill is not the same in every world (found by play: it was, in all six).
##   BW01 The Old Empire's barrow is the one it always was (the usual roster, the same plan to the hash)
##   BW02 a Dark Age: more of the dead in the hall, more of what lives in the side rooms, everybody finds a place to stand
##   BW03 the same world and seed give the same company; the halls themselves do not change
##   BW04 a merchant's goal line sends him to his own shop's name, not to look for work (the words)
##   BW05 planted fault: without the world's roster the Dark Age's barrow is The Old Empire's
##
##   godot --headless --path game --script res://tests/pr/test_barrow_by_world.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const JK := preload("res://core/journey_knobs.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var u = U.new("barrow_by_world")
	var plan := BarrowHalls.plan_for(4001, &"lakeland", &"reliquary", &"low", [])
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var reach: Dictionary = DungeonWalkability.lint(built, {keep_reach = true}).get("reach", {})
	var who := {}
	for p: String in ["old_empire", "shattered_provinces", "frontier_colonies", "dark_age"]:
		var ros := DungeonOccupants.world_roster(TownWorld.levels(JK.world_rules(p, {})))
		var l: Dictionary = DungeonBestiary.plan_data(built, reach, 4001, ros)["layout"]
		var n := {}
		for o: Dictionary in l["occupants"]:
			n[String(o["species"])] = int(n.get(String(o["species"]), 0)) + 1
		who[p] = {"n": n, "all": (l["occupants"] as Array).size(), "hash": l["layout_hash"], "errors": l["errors"], "ok": l["ok"], "usual": ros.is_empty()}
		print("%s: %s" % [p, str(who[p])])
	var always: Dictionary = DungeonBestiary.plan_data(built, reach, 4001)["layout"]
	var oe: Dictionary = who["old_empire"]
	var da: Dictionary = who["dark_age"]
	u.check(bool(oe["usual"]) and oe["hash"] == always["layout_hash"], "BW01 the usual world keeps its barrow", [oe, always["layout_hash"]])
	u.check(who.values().all(func(w: Dictionary) -> bool: return bool(w["ok"]) and (w["errors"] as Array).is_empty()) and int(da["n"]["skeleton"]) > int(oe["n"]["skeleton"])
		and int(da["n"]["goblin_tribe"]) > int(oe["n"]["goblin_tribe"]) and int(da["all"]) >= int(oe["all"]) + 4 and int(who["frontier_colonies"]["all"]) > int(oe["all"]), "BW02 a dark age's barrow is fuller", who)
	var again: Dictionary = DungeonBestiary.plan_data(built, reach, 4001, DungeonOccupants.world_roster(TownWorld.levels(JK.world_rules("dark_age", {}))))["layout"]
	u.check(again["layout_hash"] == da["hash"], "BW03 the same company again")
	var goal := UiPanelModel.shared_strings().tr_key("hud.goal.shop", {"shop": "Cobb and Daughters"})
	u.check(goal.contains("Cobb and Daughters") and goal.length() <= 96, "BW04 the merchant's goal", goal)
	u.check(DungeonBestiary.plan_data(built, reach, 4001, DungeonOccupants.world_roster(TownWorld.levels({})))["layout"]["layout_hash"] == oe["hash"], "BW05 planted fault: untold, the same barrow")
	quit(u.finish())
