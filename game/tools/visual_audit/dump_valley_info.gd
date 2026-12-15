extends SceneTree
## Phase 0 helper: prints the valley's landmarks, anchors, roads and encounter state so capture poses can be chosen
## from the real scene. Run: godot --headless --path game --script res://tools/visual_audit/dump_valley_info.gd -- out=<file.json>

var _out := "user://valley_info.json"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	call_deferred("_run")


func _v(x: Variant) -> Variant:
	if x is Vector3:
		return [snappedf(x.x, 0.01), snappedf(x.y, 0.01), snappedf(x.z, 0.01)]
	if x is Vector3i:
		return [x.x, x.y, x.z]
	if x is Vector2:
		return [snappedf(x.x, 0.01), snappedf(x.y, 0.01)]
	if x is PackedVector2Array:
		var o: Array = []
		for p: Vector2 in x:
			o.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
		return o
	if x is PackedVector3Array:
		var o3: Array = []
		for p3: Vector3 in x:
			o3.append(_v(p3))
		return o3
	if x is Dictionary:
		var d := {}
		for k in x.keys():
			d[String(k)] = _v(x[k])
		return d
	if x is Array:
		var a: Array = []
		for e in x:
			a.append(_v(e))
		return a
	if x is StringName:
		return String(x)
	if x is Object:
		return str(x)
	return x


func _run() -> void:
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(lv)
	for i in 240:
		await process_frame
	var w: Variant = lv.get("world")
	var doc := {}
	doc["player"] = _v(lv.get("player_actor").global_position)
	doc["anchors_vox"] = _v(w.get("anchors"))
	var aw := {}
	for k in (w.get("anchors") as Dictionary).keys():
		var a: Variant = w.get("anchors")[k]
		if a is Vector3i or a is Vector3:
			aw[String(k)] = _v(w.call("world_pos", Vector3(a)))
	doc["anchors_world"] = aw
	doc["landmarks"] = _v(w.call("get_landmarks"))
	doc["roads"] = _v(w.call("get_road_splines"))
	doc["river"] = _v(w.call("get_river_spline"))
	doc["combat_anchors"] = _v(w.call("get_combat_anchors"))
	var ce: Variant = lv.get("combat_encounters")
	if ce != null:
		doc["encounters"] = _v(ce.call("get_encounter_summary"))
		doc["armory"] = _v(ce.call("get_armory_rack_position"))
	doc["road_encounters"] = _v(lv.call("get_road_encounter_positions"))
	doc["wilderness"] = _v(lv.call("get_wilderness_site_positions"))
	var ws: Variant = lv.get("session").get("weather_sim")
	doc["hour"] = ws.get("hour")
	doc["draw_estimate"] = lv.call("get_total_draw_call_estimate")
	var top: Array = []
	for ch in lv.get_children():
		top.append("%s (%s)" % [ch.name, ch.get_class()])
	doc["children"] = top
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc, "  "))
	f.close()
	print("dump_valley_info -> ", _out)
	quit()
