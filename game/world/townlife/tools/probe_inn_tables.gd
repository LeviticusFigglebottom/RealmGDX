extends SceneTree
## Cloud CT: which inn of which people has tables before its benches (InnRoom, TableSets): the grown house, no world, no picture.
##   godot --headless --path game --script res://world/townlife/tools/probe_inn_tables.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var r := SettlementPlanner.rules()
	for people: String in ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]:
		var swap: Dictionary = SettlementCity.culture_rules(r, people).get("swap", {})
		for type: String in ["tavern", "inn", "wayside_inn"]:
			var model := String(swap.get(type, type))
			var pf: Dictionary = RegionSites.new().prefab({"kind": "structure", "type": model, "seed": 114, "style": {"culture": people, "biome": "mixed_forest", "wealth": 1}})
			var dw := SettlementDoors.doorway_of(pf)
			if dw.is_empty():
				print("INN %s %s as %s: no doorway" % [people, type, model])
				continue
			var rm := InnRoom.measure(pf["col"], dw["at"], dw["n"], people)
			var host := Node3D.new()
			root.add_child(host)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			var con := ConcavePolygonShape3D.new()
			con.backface_collision = true
			con.set_faces(pf["col"])
			cs.shape = con
			body.add_child(cs)
			host.add_child(body)
			for i in 3:
				await physics_frame
			var feel := TownTables.top_of(host, float(rm["floor"]))
			var fl := float(rm["floor"])
			var seats: Array = range((rm["seats"] as Array).size()).map(func(i2: int) -> Dictionary:
				var s: Dictionary = rm["seats"][i2]
				return {"key": "p%d" % i2, "pos": Vector3(s["at"].x, fl, s["at"].z), "yaw": atan2((s["face"] as Vector2).x, (s["face"] as Vector2).y)})
			var own := seats.filter(func(s2: Dictionary) -> bool:
				var y := float(feel.call(Vector2(s2["pos"].x, s2["pos"].z) + Vector2(sin(s2["yaw"]), cos(s2["yaw"])) * TableSets.rule("reach_m"))) - fl
				return y >= TableSets.rule("low_m") and y <= TableSets.rule("high_m")).size()
			var things := TableSets.plan(seats, feel, 19.0, people, 1, 7, 0, rm["tables"])
			var many := func(what: String) -> int: return things.filter(func(x: Dictionary) -> bool: return String(x["model"]).begins_with(what)).size()
			print("INN %s %s as %s: %d seats, %d at a table of the house, %d small tables, %d mugs, %d things; his own place: %s; %d stand" % [people, type, model, seats.size(), own, many.call("stand_"), many.call("mug_"), things.size(), not seats.is_empty() and things.any(func(x: Dictionary) -> bool: return x["key"] == seats.back()["key"]), (rm["stands"] as Array).size()])
			host.queue_free()
			await process_frame
	quit()
