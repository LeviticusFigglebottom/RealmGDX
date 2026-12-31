extends SceneTree
## Living water in built things (BuiltWaters, VoxelPalette.Surface.WATER). Each row has a planted fault.
##   1 the square's fountain hands on its water: two pools over a real bed, four jets that come down inside the basin
##   2 no built thing is drawn with still water: every palette group in the game named after water is living water
##   3 what stands in the basin is in water, what stands beside it is not; walking in it, an arrow and a hand leave rings
##   4 frost: thin ice does not bear, thick ice does, the jets hang, nothing rings; a thaw gives the water back
##   5 a drought lets it down
const BuiltWaters := preload("res://world/water/built_waters.gd")
const Craft := preload("res://world/grammar/voxel_craft.gd")
var _bad := 0
var _n := 0


func _ok(c: bool, what: String) -> void:
	_n += 1
	_bad += 0 if c else 1
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _initialize() -> void:
	_run.call_deferred()


## The groups named after water in the game's own scripts: [name, file].
func _named(dir: String, out: Array) -> void:
	var re := RegEx.create_from_string("&\"([a-z_]*water[a-z_]*)\",\\s*\\[\\s*\"#")
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and not dir.contains("/tests"):
			for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(dir.path_join(f))):
				out.append([StringName(m.get_string(1)), dir.path_join(f)])
	for d: String in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_named(dir.path_join(d), out)


func _still(names: Array, planted: StringName) -> Array:
	var out: Array = []
	for row: Array in names:
		var pal := VoxelPalette.new(&"empty")
		var ids := pal.register_group(row[0], ["#2c4650"], 0.0, false, VoxelPalette.Surface.GLASS)
		if row[0] == planted:
			pal._entries[ids[0]][3] = VoxelPalette.Surface.GLASS
		if pal.surface_of(ids[0]) != VoxelPalette.Surface.WATER and not row[0] in VoxelPalette.NOT_WATER:
			out.append(row)
	return out


func _run() -> void:
	# 1
	var craft := Craft.new()
	var pf: Dictionary = craft._fountain(74)
	var ws: Array = pf.get("waters", [])
	_ok(ws.size() == 2 and ((ws[0] as Dictionary)["jets"] as Array).size() == 4, "the fountain hands on two pools and four jets (%d)" % ws.size())
	if ws.size() != 2:
		quit(1)
		return
	var basin: Dictionary = ws[0]
	var bed := float(basin["bed"])
	var c: Vector3 = basin["pos"]
	var vol: VoxelVolume = pf["vol"]
	var filled := 0
	var floored := 0
	var spots := 0
	for k in 40:
		var a := TAU * k / 40.0
		for r: float in [8.0, 15.0, 22.0, 27.0]:
			var x := 42 + int(round(cos(a) * r))
			var z := 42 + int(round(sin(a) * r))
			spots += 1
			floored += 1 if vol.get_voxel(x, 8 + 2, z) != 0 else 0
			for y in range(5, 10):
				filled += 1 if vol.get_voxel(x, 8 + y, z) != 0 and r > 9.0 else 0
	_ok(floored == spots and filled == 0 and c.y - bed > 0.3, "a floor of stone under the whole basin and nothing solid in its water (%d of %d, %d; %.2f m deep)" % [floored, spots, filled, c.y - bed])
	var inside := 0
	for j: Array in basin["jets"]:
		var at := BuiltWaters.landing(j)
		inside += 1 if BuiltWaters.from_rim(basin, at.x, at.z) > 0.15 and Vector2(at.x, at.z).length() > 0.6 else 0
	var far: Array = ((basin["jets"] as Array)[0] as Array).duplicate()
	far[2] = 4.0
	var miss := BuiltWaters.landing(far)
	_ok(inside == 4 and BuiltWaters.from_rim(basin, miss.x, miss.z) < 0.0, "its jets come down in the basin (%d of 4); one flung at 4 m/s would miss it" % inside)
	# 2
	var names: Array = []
	_named("res://", names)
	var still := _still(names, &"")
	_ok(names.size() > 40 and still.is_empty(), "%d painted waters in the game, still ones: %s" % [names.size(), str(still.slice(0, 4))])
	_ok(_still(names, &"fountain_water").size() > 0, "planted: one group left as glass is found")
	# 3
	var w := BuiltWaters.new()
	root.add_child(w)
	var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(10.0, 2.0, -4.0))
	for rec: Dictionary in ws:
		w.add(BuiltWaters.at_world(rec, xf), false)
	await process_frame
	var y := 2.0 + c.y
	var foot := Vector3(11.2, 2.0 + bed, -4.0)
	_ok(is_equal_approx(w.level_at(foot), y) and w.level_at(foot + Vector3(1.4, 0.0, 0.0)) == -INF, "in the basin he stands %.2f m deep, beside it dry" % (y - foot.y))
	_ok(w.splashes == 1, "stepping in is a splash (%d)" % w.splashes)
	for k in 20:
		w.level_at(foot + Vector3(-0.03 * k, 0.0, 0.0))
	var walked := w.splashes
	_ok(walked >= 3 and walked <= 5, "0.6 m of wading leaves rings behind him (%d)" % (walked - 1))
	for k in 20:
		w.level_at(foot + Vector3(-0.57, 0.0, 0.0))
	_ok(w.splashes == walked, "standing still he leaves none")
	_ok(w.touch(Vector3(10.5, y - 0.2, -4.9)) and not w.touch(Vector3(14.0, y, -4.0)), "an arrow in it rings, one beside it does not")
	var hand := w.drink_at(Vector3(12.6, 2.0, -4.0))
	_ok(hand.is_finite() and BuiltWaters.from_rim(w.pools[0], hand.x, hand.z) > 0.0 and not w.drink_at(Vector3(15.0, 2.0, -4.0)).is_finite(), "a hand reaches it over the rim, not from afar")
	w.fault = "still"
	var before := w.splashes
	w.touch(Vector3(10.5, y, -4.9))
	_ok(w.splashes == before, "planted: water that answers nothing is seen")
	w.fault = ""
	# 4
	w.set_weather(0.0, 0.7, 0.0)
	_ok(is_equal_approx(w.level_at(foot), y) and (w.pools[0]["ice"] as StaticBody3D).collision_layer == 0 and not w.drink_at(Vector3(12.6, 2.0, -4.0)).is_finite(), "thin ice: it does not bear, and nobody drinks there")
	w.set_weather(0.0, 1.0, 0.0)
	await physics_frame
	await physics_frame
	var q := PhysicsRayQueryParameters3D.create(Vector3(11.2, y + 1.0, -4.0), Vector3(11.2, y - 1.0, -4.0), 1)
	var hit := root.get_world_3d().direct_space_state.intersect_ray(q)
	_ok(w.level_at(foot) == -INF and not hit.is_empty() and absf(float((hit.get("position", Vector3.ZERO) as Vector3).y) - y) < 0.02 and not w.touch(Vector3(10.5, y, -4.9)), "thick ice bears at the water's height and rings no more")
	w.set_weather(0.0, 0.0, 0.0)
	_ok(is_equal_approx(w.level_at(foot), y) and (w.pools[0]["ice"] as StaticBody3D).collision_layer == 0, "a thaw gives the water back")
	# 5
	w.set_weather(0.0, 0.0, 1.0)
	_ok(w.level_at(foot) < y - 0.1 and w.level_at(foot) > foot.y + 0.1, "a drought lets it down, not dry (%.2f m)" % (w.level_at(foot) - foot.y))
	w.queue_free()
	print("BUILT WATERS %d rows, %d bad" % [_n, _bad])
	quit(1 if _bad > 0 else 0)
