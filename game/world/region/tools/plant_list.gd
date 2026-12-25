extends SceneTree
## Which of Belorgard's plants moved between two commits, when a pin of test_biome_flora moves with as many plants as before.
##   on the old commit and on the new:  godot --headless --path game --script res://world/region/tools/plant_list.gd -- out=<file>
##   then, on the new:                  ... plant_list.gd -- old=<file> new=<file> [near=6]
## The second prints every plant that is not where it was, how far it went, and how far it stands from the ground that was mended
## (stands, watering place, mill race, falls' shelf); ends in FAR n: those farther than `near` metres from all of it.

const TestT := preload("res://world/region/tests/test_biome_flora.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.substr(s.find("=") + 1)
	if a.has("out"):
		var f := FileAccess.open(String(a["out"]), FileAccess.WRITE)
		f.store_var({"voxel": _list("0"), "live": _list("")})
		f.close()
	else:
		var old: Dictionary = FileAccess.open(String(a["old"]), FileAccess.READ).get_var()
		var new: Dictionary = FileAccess.open(String(a["new"]), FileAccess.READ).get_var()
		for which: String in ["voxel", "live"]:
			_compare(which, old[which], new[which], float(a.get("near", "6")))
	quit(0)


func _list(fine: String) -> Dictionary:
	OS.set_environment("REALM_FINE_FLORA", fine)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	print("LIST fine '%s': digest %s" % [fine, TestT.bel_digest(vw.overworld, fine == "0")])
	var out := {}
	var side := int(512.0 / VoxelOverworld.SCATTER_M)
	vw.overworld._scatter_flora(out, Rect2i(0, 0, side, side), Rect2(-253.0, -253.0, 506.0, 506.0))
	vw.free()
	return out


func _mended() -> Array:
	var c := (SitePlan as Script).get_script_constant_map()
	var out: Array = []
	for group: String in ["STANDS", "WATERING"]:
		for row: Array in c.get(group, []):
			out.append([group, row[0]])
	var race: PackedVector2Array = c.get("RACE", PackedVector2Array())
	for i in race.size() - 1:
		for q in 5:
			out.append(["RACE", race[i].lerp(race[i + 1], q / 4.0)])
	out.append(["FALLS_SPIT", c["FALLS_SPIT"]])
	return out


func _compare(which: String, old: Dictionary, new: Dictionary, near: float) -> void:
	var mended := _mended()
	var kinds := old.duplicate()
	kinds.merge(new)
	var moved := 0
	var same := 0
	var far := 0
	for k: String in kinds:
		var was := {}
		for xf: Transform3D in old.get(k, []):
			was[xf] = int(was.get(xf, 0)) + 1
		var fresh: Array[Transform3D] = []
		for xf: Transform3D in new.get(k, []):
			if int(was.get(xf, 0)) > 0:
				was[xf] = int(was[xf]) - 1
				same += 1
			else:
				fresh.append(xf)
		var gone: Array[Transform3D] = []
		for xf: Transform3D in was:
			for i in int(was[xf]):
				gone.append(xf)
		# Each fresh one belongs to the nearest that is gone; what is left over on either side came or went.
		for xf: Transform3D in fresh:
			var best := -1
			for i in gone.size():
				if best < 0 or gone[i].origin.distance_to(xf.origin) < gone[best].origin.distance_to(xf.origin):
					best = i
			moved += 1
			if best < 0:
				far += _row(which, k, "came", xf.origin, xf.origin, mended, near)
			else:
				far += _row(which, k, "moved", gone[best].origin, xf.origin, mended, near)
				gone.remove_at(best)
		for xf: Transform3D in gone:
			moved += 1
			far += _row(which, k, "went", xf.origin, xf.origin, mended, near)
	print("%s: %d stand as before, %d do not; FAR %d" % [which, same, moved, far])


func _row(which: String, kind: String, what: String, a: Vector3, b: Vector3, mended: Array, near: float) -> int:
	var d := INF
	var by := ""
	for m: Array in mended:
		var at: Vector2 = m[1]
		var away := maxf(at.distance_to(Vector2(a.x, a.z)), at.distance_to(Vector2(b.x, b.z)))
		if away < d:
			d = away
			by = m[0]
	print("%s %s %s (%.2f, %.2f, %.2f) -> (%.2f, %.2f, %.2f); %.1f m from %s%s" % [which, what, kind, a.x, a.y, a.z, b.x, b.y, b.z, d, by, "  FAR" if d > near else ""])
	return 1 if d > near else 0
