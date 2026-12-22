extends SceneTree
## World hand-off (docs/visual-audit/world/README.md, "AI track"): zones that belorgard_places.json marks
## `"furniture": "world"` (the Flagon's inn_bar and inn_tables, inside the walkable hall) get no AI seats, tables,
## serving board or casks; World's hall already has its benches, tables, bar and kegs there.
##   WF01  the places data marks inn_bar and inn_tables as world-furnished, and BelorgardPlaces keeps the mark
##   WF02  the residents' merged furniture mesh has no vertex inside the Flagon's taproom
##   WF03  the standing goods list has nothing inside the taproom (no casks by a serving board)
##   WF04  control: the rest of the town keeps its AI furniture (seats outside the hall)
##
##   godot --headless --path game --script res://tests/slice_ws2/test_world_furnished_inn.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(gid: String, cond: bool, msg: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, msg, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, msg, ("" if detail == "" else " -- " + detail)])


func _run() -> void:
	print("WORLD-FURNISHED INN ZONES -- no AI furniture inside the Flagon's hall")
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 42, jump_in_year = 0, player_slots = [0]})
	var vw := ValleyWorld.new()
	vw.name = "FurnishWorld"
	root.add_child(vw)
	vw.build_valley(sess, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = true, build_nav = false})
	for _i in 3:
		await physics_frame
	var ls := vw.landscape
	var host := Node.new()
	host.name = "FurnishHost"
	root.add_child(host)
	var d := AiDirector.new()
	host.add_child(d)
	d.setup(host, vw, {"world_seed": 42, "visuals": true, "fixed_minute": 19.0 * 60.0, "ai_traffic": false, "ai_wildlife": false,
		"ai_bark_labels": false})
	var places: BelorgardPlaces = d.places
	var marked: Array = []
	for zk: String in places.zones.keys():
		if String((places.zones[zk] as Dictionary).get("furniture", "")) == "world":
			marked.append(zk)
	marked.sort()
	_ok("WF01", "inn_bar" in marked and "inn_tables" in marked and not ls.tavern_entry.is_empty(),
		"inn_bar and inn_tables are world-furnished and the hall exists", "marked=%s" % str(marked))

	var res: ValleyResidents = d.residents
	var furn: MeshInstance3D = res.get("_furniture") as MeshInstance3D
	var inside := 0
	var outside := 0
	if furn != null and furn.mesh != null:
		var xf := furn.global_transform
		for si in furn.mesh.get_surface_count():
			var verts: PackedVector3Array = furn.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for vtx: Vector3 in verts:
				if ls.in_tavern(xf * vtx):
					inside += 1
				else:
					outside += 1
	_ok("WF02", furn != null and inside == 0, "no AI seat, table or serving board inside the Flagon's taproom",
		"vertices inside=%d outside=%d" % [inside, outside])
	var goods: Array = res.call(&"_goods_list")
	var goods_in := goods.filter(func(g: Dictionary) -> bool: return ls.in_tavern(g["pos"] as Vector3))
	_ok("WF03", goods_in.is_empty(), "no AI casks or crates inside the taproom", "goods=%d inside=%d" % [goods.size(), goods_in.size()])
	var seats_out := 0
	for sid: String in places.seats.keys():
		var z := String((places.seats[sid] as Dictionary).get("zone", ""))
		if z != "inn_bar" and z != "inn_tables":
			seats_out += 1
	_ok("WF04", outside > 0 and seats_out > 0, "the rest of the town keeps its AI furniture", "seats outside the hall=%d" % seats_out)

	host.queue_free()
	vw.queue_free()
	for _i in 4:
		await process_frame
	print("WORLD_FURNISHED_INN_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
