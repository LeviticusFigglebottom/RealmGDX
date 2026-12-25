extends SceneTree
## What a country keeps in memory (RegionPager._wanted_keys, _want_far_sites, _let_go_of_keys; RegionSites.forget):
##   C1 every site's silhouette comes with only a few houses held for it at a time, on a disk without any;
##   C2 at home no more houses are held than the sites near need, and the number does not rise with the number of sites
##      in the country (planted: every site wanted, as it once was);
##   C3 a silhouette made house by house is the one made in plan order; from disk it is the same again;
##   C4 a house let go leaves its door, chimney and lamps, and comes back the same; a burnt one comes back burnt;
##   C5 a ride at a gallop to the largest place: in every frame each site is whole or shows its silhouette, and never both;
##      how far off each was when it turned whole (planted: slow reading brings that nearer);
##   C7 one set down in the middle of the place is held until it stands whole (planted: just before, houses_stand says no);
##   C8 the same while a second player plays at home: no more houses at a time than in play, no frame on the card's budget;
##   C6 the place left again: the houses go, and a third visit holds no more than the first.
## godot --headless --path game --script res://world/region/tests/test_country_holds.gd [-- cold=1]
## cold=1 first empties the disk cache of finished houses (minutes: every house of the country is grown).

const Job := preload("res://world/grammar/voxel_craft_job.gd")
const GALLOP := 14.0

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## The way it was before houses were let go: part by part in plan order, into one page's arrays.
static func _in_plan_order(kit: RegionSites, st: Dictionary) -> Array:
	var f := RegionSites.FarSite.new(st)
	for p: Dictionary in st["parts"]:
		var pf := kit.prefab(p)
		if pf.is_empty():
			continue
		for sf: Array in kit._surface_arrays(RegionSites.part_key(p)):
			if not bool(sf[1]):
				RegionSites._rasterise(sf[0] as Array, RegionSites.part_xf(p), f.cells, f.top, f.tc, f.sc)
	return kit.far_end(f)["arrays"]


static func _near_kinds(rg: RegionPager, at: Vector3) -> int:
	var ks := {}
	for run in rg.site_runs:
		if rg._distance(run.rect, [at] as Array[Vector3]) <= rg.load_m + RegionPager.HOLD_MORE_M:
			for k: String in run.keys:
				ks[k] = true
	return ks.size()


static func _folded(rg: RegionPager, run: RegionPager.SiteRun) -> bool:
	var fs: MeshInstance3D = rg.far_sites.get(run.block.page.id)
	if fs == null:
		return true
	var lm: Variant = (fs.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"live_mask")
	return lm is PackedInt32Array and (lm as PackedInt32Array).size() == 4 and ((lm as PackedInt32Array)[run.slot >> 5] >> (run.slot & 31)) & 1 != 0


## Rides from `a` to `b`; {bad, first_bad, whole: {site id: distance when it turned whole}, held_most}.
func _ride(rg: RegionPager, at: Array, a: Vector3, b: Vector3) -> Dictionary:
	var out := {"bad": 0, "first_bad": "", "whole": {}, "held_most": 0}
	var was := {}
	for run in rg.site_runs:
		was[run] = run.state == RegionPager.LIVE
	var t0 := Time.get_ticks_usec()
	var length := a.distance_to(b)
	while true:
		var gone := float(Time.get_ticks_usec() - t0) / 1.0e6 * GALLOP
		at[0] = a.lerp(b, minf(gone / length, 1.0))
		await process_frame
		out["held_most"] = maxi(int(out["held_most"]), rg.sites_kit.held())
		for run2 in rg.site_runs:
			var node := run2.block.root.get_node_or_null(NodePath("Site_%s" % String(run2.st["id"]))) as Node3D if run2.block.root != null else null
			var whole := node != null and node.visible
			if whole == not _folded(rg, run2):
				out["bad"] = int(out["bad"]) + 1
				if String(out["first_bad"]) == "":
					out["first_bad"] = "%s %s at %.0f m" % [run2.st["id"], "both" if whole else "neither", rg._distance(run2.rect, [at[0]] as Array[Vector3])]
			if whole and not bool(was[run2]):
				(out["whole"] as Dictionary)[String(run2.st["id"])] = rg._distance(run2.rect, [at[0]] as Array[Vector3])
			was[run2] = whole
		if gone >= length:
			break
	return out


func _wait(rg: RegionPager, done: Callable, ms: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - t0 < ms:
		await process_frame
	return done.call()


static func _least(d: Dictionary) -> float:
	var m := INF
	for v: float in d.values():
		m = minf(m, v)
	return m


static func _at_rest(rg: RegionPager) -> bool:
	return rg._commit.is_empty() and rg._misc_steps.is_empty() and rg._grow.is_empty() and rg._drop_tasks.is_empty() and rg._to_store.is_empty() \
		and not rg.site_runs.any(func(r: Variant) -> bool: return r.state == RegionPager.WORKING or r.state == RegionPager.COMMITTING) \
		and not rg.pages.values().any(func(g: Variant) -> bool: return g.task >= 0)


## Megabytes of the packed arrays in a kit's store.
static func _mb_of(v: Variant) -> int:
	return _bytes_of(v) / 1048576


static func _bytes_of(v: Variant) -> int:
	if v is Dictionary:
		return _bytes_of((v as Dictionary).values())
	if v is Array:
		var n := 0
		for x: Variant in v:
			n += _bytes_of(x)
		return n
	match typeof(v):
		TYPE_PACKED_BYTE_ARRAY: return v.size()
		TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT32_ARRAY: return v.size() * 4
		TYPE_PACKED_VECTOR2_ARRAY: return v.size() * 8
		TYPE_PACKED_VECTOR3_ARRAY: return v.size() * 12
		TYPE_PACKED_COLOR_ARRAY: return v.size() * 16
	return 0


var _high := 0                            # MB, the most static memory in any frame of a visit


func _run() -> void:
	if "cold=1" in OS.get_cmdline_user_args():
		for f: String in DirAccess.get_files_at(Job.CACHE_DIR):
			if f.begins_with(Job.PF_PREFIX):
				DirAccess.remove_absolute(Job.CACHE_DIR + "/" + f)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg: RegionPager = vw.region
	if rg == null or rg.site_runs.is_empty():
		_ok(false, "C0 the valley stands with a country round it")
		return _end()
	var home := Vector3(0, 5, 0)
	var at := [home]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]]
	rg.near_first = not "order=old" in OS.get_cmdline_user_args()          # as the tasks finished, and a look every frame
	rg.look_always = not rg.near_first
	rg.keep_ms = 3000
	var all := {}
	var largest: RegionPager.SiteRun = rg.site_runs[0]
	for run in rg.site_runs:
		for k: String in run.keys:
			all[k] = true
		if run.keys.size() > largest.keys.size():
			largest = run
	var near := _near_kinds(rg, home)
	print("     %d sites, %d kinds of house in the country, %d of them near home; the largest place %s, %d kinds, %.0f m off" % [
		rg.site_runs.size(), all.size(), near, largest.st["id"], largest.keys.size(), rg._distance(largest.rect, [home] as Array[Vector3])])

	# C1
	var t0 := Time.get_ticks_msec()
	var most := 0
	while not rg.far_sites_ready() and Time.get_ticks_msec() - t0 < 1500000:
		await process_frame
		most = maxi(most, rg.sites_kit.held())
	var few := near + rg.growers * 2 + RegionPager.STORE_MOST + 4
	_ok(rg.far_sites_ready() and most <= few, "C1 every silhouette stands after %.1f s; at most %d houses were held for it (near home %d, allowed %d, in the country %d)" % [
		(Time.get_ticks_msec() - t0) / 1000.0, most, near, few, all.size()])
	await _wait(rg, func() -> bool: return rg._far_run == null and rg._to_store.is_empty() and rg._store_task < 0 and rg.sites_kit.held() <= near, 600000)

	# C2
	_ok(rg.sites_kit.held() <= near, "C2 at home %d houses are held, the sites near need %d" % [rg.sites_kit.held(), near])
	rg._want_at = -100000
	var one := rg._wanted_keys([home] as Array[Vector3], [] as Array[Vector3]).size()
	var real: Array[RegionPager.SiteRun] = rg.site_runs.duplicate()
	for k2 in 200:
		var r := RegionPager.SiteRun.new()
		r.st = largest.st
		r.block = largest.block
		r.rect = Rect2(Vector2(5000.0 + 100.0 * k2, 0.0), Vector2(40, 40))
		r.keys = ["planted %d" % k2] as Array[String]
		rg.site_runs.append(r)
	rg._want_at = -100000
	var many := rg._wanted_keys([home] as Array[Vector3], [] as Array[Vector3]).size()
	rg.hold_all = true
	rg._want_at = -100000
	var planted := rg._wanted_keys([home] as Array[Vector3], [] as Array[Vector3]).size()
	rg.hold_all = false
	rg.site_runs = real
	rg._want_at = -100000
	rg._wanted_keys([home] as Array[Vector3], [] as Array[Vector3])
	_ok(many == one, "C2 two hundred more places far off: %d kinds wanted at home, %d before" % [many, one])
	_ok(planted >= one + 200, "C2 planted, every site wanted as it once was: %d" % planted)

	# C3
	var st: Dictionary = largest.st
	var kit := RegionSites.new()
	kit.drop_meshes = true
	kit.turf_of = rg._site_turf
	var got := kit.far_find(st)
	var ref := _in_plan_order(kit, st)
	_ok(got.has("arrays") and (got["missing"] as Array).is_empty(), "C3 the largest place's silhouette and all its houses are on disk")
	if got.has("arrays"):
		var a1: Array = got["arrays"]
		var worst := 0.0
		var cols: PackedColorArray = a1[Mesh.ARRAY_COLOR]
		var rc: PackedColorArray = ref[Mesh.ARRAY_COLOR]
		var off := 0
		var where := ""
		for i in mini(cols.size(), rc.size()):
			if not cols[i].is_equal_approx(rc[i]) and maxf(absf(cols[i].r - rc[i].r), absf(cols[i].g - rc[i].g)) > 0.02:
				off += 1
				if off <= 6:
					where += " %s %s %s;" % [(a1[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i] - Vector3(st["pos"].x, st["y"], st["pos"].y), cols[i], rc[i]]
			worst = maxf(worst, maxf(absf(cols[i].r - rc[i].r), maxf(absf(cols[i].g - rc[i].g), absf(cols[i].b - rc[i].b))))
		_ok(a1[Mesh.ARRAY_VERTEX] == ref[Mesh.ARRAY_VERTEX] and a1[Mesh.ARRAY_INDEX] == ref[Mesh.ARRAY_INDEX] and worst <= 0.02,
			"C3 house by house it is the one made in plan order (%d corners, %d; no colour further off than %.4f; %d are:%s)" % [cols.size(), rc.size(), worst, off, where])

	# C4
	var part: Dictionary = {}
	for p: Dictionary in st["parts"]:
		if String(p["kind"]) == "structure" and not p.has("wall") and (kit.prefab(p) as Dictionary).has("front_door"):
			part = p
			break
	if part.is_empty():
		_ok(false, "C4 a house with a door")
	else:
		var key := RegionSites.part_key(part)
		var before := kit.prefab(part)
		var door := SettlementDoors.doorway_of(before)
		var surf: Array = kit._surface_arrays(key).duplicate(true)
		kit.forget(key)
		var light: Dictionary = kit._prefabs[key]
		_ok(SettlementDoors.doorway_of(light) == door and not door.is_empty() and light.get("top") == before.get("top") and light.get("lights") == before.get("lights") and not light.has("col")
				and not kit._surfs.has(key), "C4 a house let go leaves its door, chimney and lamps, and nothing heavy")
		var back := kit.prefab(part)
		_ok(not back.has("dropped") and back["col"] == before["col"] and kit._surface_arrays(key) == surf, "C4 it comes back the same")
		var burnt := part.duplicate(true)
		var slot := "look" if burnt.has("look") else "style"
		(burnt[slot] as Dictionary)["state"] = "burnt"
		_ok(RegionSites.part_key(burnt) != key, "C4 a burnt house is a kind of its own, on disk too")

	# C5
	var c: Vector2 = largest.st["pos"]
	var town := Vector3(c.x, 5, c.y)
	var r1 := await _ride(rg, at, home, town)
	_ok(int(r1["bad"]) == 0, "C5 every site whole or a silhouette, never neither or both, in every frame of the ride (%d frames bad; first: %s)" % [r1["bad"], r1["first_bad"]])
	var in_town: float = (r1["whole"] as Dictionary).get(String(largest.st["id"]), -1.0)
	print("     turned whole at (m): %s" % str(r1["whole"]))
	_ok(in_town > 0.0, "C5 %s turned whole %.0f m before the rider" % [largest.st["id"], in_town])
	# C6
	var held1 := int(r1["held_most"])
	var mem := []
	var visits := 2                        # visits=6: a leak climbs with every one, what is given back late does not
	for u: String in OS.get_cmdline_user_args():
		if u.begins_with("visits="):
			visits = maxi(2, u.get_slice("=", 1).to_int())
	process_frame.connect(func() -> void: _high = maxi(_high, OS.get_static_memory_usage() / 1048576))
	var highs := []
	_high = 0
	for visit in visits:
		await _ride(rg, at, town, home)
		at[0] = home
		await _wait(rg, func() -> bool: return rg.sites_kit.held() <= near, 120000)
		# Weighed at rest: a page's field is tens of megabytes, and one more or fewer still on its way out was the whole difference.
		var calm := [0]
		await _wait(rg, func() -> bool:
			calm[0] = int(calm[0]) + 1 if _at_rest(rg) else 0
			return int(calm[0]) > 180, 120000)
		print("     weighed at home, visit %d: at rest %s, %d page fields, %d blocks live, %d houses, surfaces %d MB, packed %d MB, static %d MB" % [visit + 1, _at_rest(rg),
			rg.pages.values().filter(func(g: Variant) -> bool: return g.field != null).size(), int(rg.stats["blocks_live"]), rg.sites_kit.held(), _mb_of(rg.sites_kit._surfs), _mb_of(rg.sites_kit._zipped),
			OS.get_static_memory_usage() / 1048576])
		mem.append([rg.sites_kit.held(), OS.get_static_memory_usage() / 1048576])
		highs.append(_high)
		_high = 0
		if visit == visits - 1:
			break
		var r2 := await _ride(rg, at, home, town)
		held1 = maxi(held1, 0)
		_ok(int(r2["bad"]) == 0 and int(r2["held_most"]) <= held1 + 4, "C6 the second visit holds %d houses at most, the first %d" % [r2["held_most"], held1])
	var at_rest := mem.map(func(m: Array) -> int: return m[1])
	_ok(mem.all(func(m: Array) -> bool: return int(m[0]) <= near), "C6 home again, %s houses are held (near home: %d); static memory at rest %s MB, the highest on each way %s MB" % [
		mem.map(func(m: Array) -> int: return m[0]), near, at_rest, highs])
	_ok(int(at_rest.max()) <= int(at_rest[0]) + 24, "C6 it does not grow from one visit to the next")
	# C7: as after a quick load, from far off into the middle of the place.
	at[0] = home
	await _wait(rg, func() -> bool: return largest.state != RegionPager.LIVE, 120000)
	var body := CharacterBody3D.new()
	vw.add_child(body)
	body.global_position = Vector3(0, vw.ground_y_at(0, 0) + 1.0, 0)
	var open := town
	open.y = vw.ground_y_at(town.x, town.z) + 1.0
	rg.focus_fn = func() -> Array[Vector3]: return vw.held_points() if not vw.held_points().is_empty() else ([at[0]] as Array[Vector3])
	_ok(not rg.houses_stand(open), "C7 planted: before the arrival nothing stands there, and houses_stand says so")
	var t7 := Time.get_ticks_msec()
	var held := bool(vw.arrive(body, open).get("held", false))
	var words := {}
	var at_work := [0]
	await _wait(rg, func() -> bool:
		at_work[0] = maxi(at_work[0], rg._grow.size())
		words[vw.houses_words(open)] = true
		return not vw.is_held(body), 120000)
	print("     the card said: %s" % " / ".join(words.keys()))
	_ok(words.size() >= 3 and vw.houses_words(open) == "", "C7 the card says what is being built, in %d different lines, and nothing once it stands" % words.size())
	_ok(held and not vw.is_held(body) and largest.state == RegionPager.LIVE and rg.houses_stand(open),
		"C7 set down in %s after %.1f s, and it stands whole" % [largest.st["id"], (Time.get_ticks_msec() - t7) / 1000.0])
	_ok(rg.held_growers <= rg.growers or at_work[0] > rg.growers, "C7 while one is held %d houses are made at a time (%d in play, planted: held_growers = growers)" % [at_work[0], rg.growers])
	# C8: the same place made for one who is held while a second player stands at home: what he has of the threads and the
	#     frame is as in play (planted: ALL_HELD_M would have to reach across the country).
	body.global_position = Vector3(0, vw.ground_y_at(0, 0) + 1.0, 0)
	at[0] = home
	await _wait(rg, func() -> bool: return largest.state != RegionPager.LIVE, 120000)
	rg.focus_fn = func() -> Array[Vector3]: return ([at[0]] as Array[Vector3]) + vw.held_points()
	var held2 := bool(vw.arrive(body, open).get("held", false))
	var beside := [0, 0]
	await _wait(rg, func() -> bool:
		beside[0] = maxi(beside[0], rg._grow.size())
		beside[1] += 1 if rg._all_held else 0
		return not vw.is_held(body), 120000)
	_ok(held2 and beside[0] <= rg.growers and beside[1] == 0 and largest.state == RegionPager.LIVE,
		"C8 made while another plays: %d houses at a time at most (in play %d), %d frames with the card's budget" % [beside[0], rg.growers, beside[1]])
	body.queue_free()
	at[0] = home
	await _wait(rg, func() -> bool: return rg.sites_kit.held() <= near, 120000)
	rg.sites_kit.grow_delay_ms = 4000
	var r3 := await _ride(rg, at, home, town)
	var late: float = (r3["whole"] as Dictionary).get(String(largest.st["id"]), 0.0)
	_ok(late < in_town - 20.0 and int(r3["bad"]) == 0, "C5 planted, each house four seconds slow to read: whole only %.0f m off, and its silhouette till then" % late)
	_end()


func _end() -> void:
	print("COUNTRY HOLDS: %s (%d/%d)" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(0 if fails == 0 else 1)
