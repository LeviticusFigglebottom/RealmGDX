extends SceneTree
## Grown houses kept on disk finished (VoxelCraftJob.pf_store / pf_read / prune, RegionSites.store_finished):
##   F1 a town house read back is the one grown: surfaces, collision, lights, door and far mesh, with no mesh sent to the card;
##   F2 a file cut short, with one byte changed, empty or of another version is grown anew (planted: each of the four);
##   F3 the cache is held to a size, the longest unused going first, never a file this process uses
##      (planted: the same oldest file, not marked as used, goes);
##   F4 a house kept without its far mesh is grown again for a town that draws it as an instance;
##   F5 another build's houses are never found: its sources' hash is part of the name;
##   F7 a dressing's prop is held once, as surfaces, the same as its mesh had; stored and idle it goes, and comes back the
##      same from disk (planted: one just asked for stays, and one not on disk stays);
##   F6 a place of interest goes to disk under what it was told to grow.
## godot --headless --path game --script res://world/region/tests/test_finished_houses.gd

const Job := preload("res://world/grammar/voxel_craft_job.gd")
const DIR := "user://cache_test_finished"

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


static func _part(variant: bool) -> Dictionary:
	var p := {"id": "b", "kind": "structure", "type": "cottage", "pos": Vector2.ZERO, "rot": 0, "seed": 9254, "y": 1.0,
		"style": {"culture": "hearthfolk", "biome": "lakeland", "wealth": 2, "look": {"walls": "whitewash", "roof": "shingle"}}}
	if variant:
		p["variant"] = 0
	return p


## A kit that has grown and read the part, as the pager leaves it.
static func _grown(part: Dictionary) -> RegionSites:
	var kit := RegionSites.new()
	kit.drop_meshes = true
	kit.prefab(part)
	var key := RegionSites.part_key(part)
	for si in kit.surface_count(key):
		kit.read_surface(key, si)
	kit.mark_key_ready(key)
	return kit


static func _path(kit: RegionSites, part: Dictionary) -> String:
	var job := Job.new()
	job._src_hash = kit._src_hash
	return job._pf_path(RegionSites._disk_key(part))


static func _same(a: RegionSites, b: RegionSites, part: Dictionary) -> bool:
	var key := RegionSites.part_key(part)
	var x: Dictionary = a._prefabs[key]
	var y: Dictionary = b._prefabs[key]
	for k: String in x:
		if k not in ["mesh", "grow_ms", "pf_cached", "vol"] and x[k] != y.get(k):
			print("     differs: ", k)
			return false
	return a._surface_arrays(key) == b._surface_arrays(key) and a._surfaces(key + "|coarse") == b._surfaces(key + "|coarse")


func _run() -> void:
	var part := _part(true)
	var key := RegionSites.part_key(part)
	var probe := RegionSites.new()
	probe._src_hash = Job._sources_hash()
	if probe._src_hash == "":
		_ok(false, "F0 the cache is on (REALM_NO_FIELD_CACHE unset)")
		return _end()
	var path := _path(probe, part)
	DirAccess.remove_absolute(path)
	var a := _grown(part)
	_ok(a.store_finished(part) and FileAccess.file_exists(path) and not a._surfaces(key).is_empty(), "F1 a grown house goes to disk (%.0f KB)" % (FileAccess.get_size(path) / 1024.0))
	var t := Time.get_ticks_usec()
	var b := RegionSites.new()
	b.drop_meshes = true
	b.prefab(part)
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	_ok(b.from_disk(key) and b.surface_count(key) == 0, "F1 it comes back in %.0f ms (grown: %.0f) and asks nothing of the card" % [ms, float(a.grow_ms[key])])
	_ok(_same(a, b, part) and not a._surfaces(key + "|coarse").is_empty(), "F1 the same house: surfaces, collision, lights, door and far mesh")
	_ok(not (b._prefabs[key] as Dictionary).has("surfaces"), "F1 its surfaces are held once, where they can be put away")
	_ok(not b.store_finished(part), "F1 what came from disk is not written again")
	var good := FileAccess.get_file_as_bytes(path)
	var bad := {}
	bad["cut short"] = good.slice(0, good.size() / 2)
	var one := good.duplicate()                # (changed before it goes into the dictionary: a cast from there is a copy)
	one[one.size() / 2] ^= 1
	bad["one byte changed"] = one
	bad["empty"] = PackedByteArray()
	var older := good.duplicate()
	older[4] = Job.PF_VERSION - 1
	bad["another version"] = older
	for what: String in bad:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_buffer(bad[what])
		f.close()
		var c := _grown(part)
		_ok(bad[what] != good and not c.from_disk(key) and _same(a, c, part), "F2 planted, a file %s: grown anew, the same house" % what)
	# F4: the valley's way of keeping it, without a far mesh.
	DirAccess.remove_absolute(path)
	var single := _grown(_part(false))
	single.store_finished(_part(false))
	var d := _grown(part)
	_ok(RegionSites.part_key(_part(false)) == key and FileAccess.file_exists(path) and not d.from_disk(key) and not d._surfaces(key + "|coarse").is_empty(),
		"F4 kept without a far mesh: a town grows it again with one")
	d.store_finished(part)
	var other := RegionSites.new()
	other._src_hash = "another build"
	_ok(_path(other, part) != path and not FileAccess.file_exists(_path(other, part)), "F5 another build does not find it")
	# F6
	var poi := {"kind": "poi", "type": "x", "seed": 3, "spec": {"a": 1, "at": Vector2(1, 2)}}
	var poi2 := {"kind": "poi", "type": "x", "seed": 3, "spec": {"a": 2, "at": Vector2(1, 2)}}
	_ok(RegionSites._disk_key(poi) != RegionSites._disk_key(poi2) and RegionSites._disk_key(poi).begins_with(RegionSites.part_key(poi)), "F6 two places of one kind and seed told differently are two files")
	_props()
	_without_the_card()
	_prune()
	_end()


## What a site draws of a prop: its surfaces merged, turned and moved.
static func _merged(arrays: Array) -> Array:
	var bt := RegionSites.Kit.Batch.new()
	for sf: Array in arrays:
		bt.add_arrays(sf[0] as Array, Transform3D(Basis(Vector3.UP, 0.7), Vector3(3, 1, -2)), bool(sf[1]))
	return [bt.v, bt.n, bt.c, bt.uv, bt.uv2, bt.ix, bt.gv, bt.gn, bt.gc, bt.guv, bt.guv2, bt.gix]


func _props() -> void:
	var p := {"id": "dress", "kind": "prop", "type": "barrels", "seed": 5}
	var k := RegionSites.part_key(p)
	var kit := RegionSites.new()
	kit.drop_meshes = true
	kit._src_hash = Job._sources_hash()
	DirAccess.remove_absolute(_path(kit, p))
	var plain := RegionSites.new()
	var want := plain.mesh_arrays(plain.prefab(p)["mesh"])
	var got := kit.prop_surfaces(p)
	_ok(not want.is_empty() and _off(_merged(got["arrays"]), _merged(want)) == "" and (kit._prefabs[k] as Dictionary)["mesh"] == null, "F7 a prop's surfaces make what its mesh made in a town's merged dressing, and no mesh stays")
	_ok(kit.forget_idle_props(0) == 0 and kit.held() == 1, "F7 planted, not on disk: it stays")
	var todo := kit.props_to_store()
	_ok(todo.size() == 1 and kit.props_to_store().is_empty() and kit.store_finished(todo[0]), "F7 it is named once for the disk, and goes there")
	_ok(kit.forget_idle_props(60000) == 0 and kit.held() == 1, "F7 planted, asked for just now: it stays")
	_ok(kit.forget_idle_props(0) == 1 and kit.held() == 0 and not kit._surfs.has(k), "F7 idle and on disk: it goes")
	var again: Array = kit.prop_surfaces(p)["arrays"]
	_ok(again == got["arrays"] and _off(_merged(again), _merged(want)) == "" and kit.from_disk(k), "F7 asked for again it comes from disk, the same")


## "" when two lists of packed arrays say the same: places, UVs and indices to the bit; colours within the step of 8 bits and normals
## within the card's rounding, which only what was read back from it has gone through.
static func _off(a: Array, b: Array) -> String:
	if a.size() != b.size():
		return "%d and %d lists" % [a.size(), b.size()]
	for i in a.size():
		var x: Variant = a[i]
		var y: Variant = b[i]
		if typeof(x) != typeof(y) or (typeof(x) != TYPE_NIL and x.size() != y.size()):
			return "list %d: %s, %s" % [i, type_string(typeof(x)), type_string(typeof(y))]
		if typeof(x) == TYPE_NIL or x == y:
			continue
		if x is PackedColorArray:
			for k in x.size():
				var d: Color = x[k] - y[k]
				if maxf(maxf(absf(d.r), absf(d.g)), maxf(absf(d.b), absf(d.a))) > 1.02 / 255.0:
					return "list %d, colour %d: %s, %s" % [i, k, x[k], y[k]]
		elif x is PackedVector3Array:
			for k in x.size():
				if x[k] != y[k] and (absf((x[k] as Vector3).length() - 1.0) > 0.001 or (x[k] as Vector3).distance_to(y[k]) > 0.0002):
					return "list %d, vector %d: %s, %s" % [i, k, x[k], y[k]]
		else:
			return "list %d differs" % i
	return ""


static func _lists(surfs: Array) -> Array:
	var out: Array = []
	for sf: Array in surfs:
		for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
			out.append(sf[0][slot])
		out.append(PackedInt32Array([int(bool(sf[1]))]))
	return out


## F8: what is grown to be merged never goes to the card: nothing to read back, and the same as reading back gave.
func _without_the_card() -> void:
	_ok(ClassDB.class_has_method(&"VoxelVolume", &"mesh_surfaces"), "F8 the voxel library hands out a volume's surfaces as arrays")
	var parts: Array[Dictionary] = [_part(true)]
	for kind: String in ["smithy", "tavern", "granary", "blackhouse", "roundhouse", "fishery"]:
		parts.append({"id": "b", "kind": "structure", "type": kind, "seed": 77})
	for kind2: String in ["barrels", "lamp_clan", "notice_board", "field_corner_scarecrow", "market_stall", "roadside_campfire", "handcart", "hay_rick_and_wain",
			"hay_wagon", "jetty", "stone_bridge", "tavern_hall"]:
		parts.append({"id": "d", "kind": "prop", "type": kind2, "seed": 5})
	var same: Array[String] = []
	var off: Array[String] = []
	var read_back := [0, 0]
	for part in parts:
		var key := RegionSites.part_key(part)
		var pair: Array[Array] = []
		for k in 2:
			var kit := RegionSites.new()
			kit.drop_meshes = true
			kit.as_arrays = k == 1
			kit._src_hash = Job._sources_hash()
			DirAccess.remove_absolute(_path(kit, part))
			kit.prefab(part)
			read_back[k] += kit.surface_count(key)
			for si in kit.surface_count(key):
				kit.read_surface(key, si)
			kit.mark_key_ready(key)
			pair.append(_lists(kit._surface_arrays(key)))
		var what := "nothing grown" if pair[0].is_empty() else _off(pair[0], pair[1])
		(same if what == "" else off).append(String(part["type"]) + ("" if what == "" else " (%s)" % what))
	_ok(read_back[0] > 10 and read_back[1] == 0, "F8 as meshes the card is asked for %d surfaces, as arrays for %d" % read_back)
	_ok(off.is_empty() and same.size() == parts.size(), "F8 the same as read back: %s; not the same: %s" % [same, off])
	var bent := _lists([[_first_arrays(parts[0]), false]])
	var pts: PackedVector3Array = bent[0]      # a copy: put back
	pts[0] += Vector3(0.01, 0, 0)
	bent[0] = pts
	_ok(_off(bent, _lists([[_first_arrays(parts[0]), false]])) != "", "F8 planted, one corner a centimetre off: told")


static func _first_arrays(part: Dictionary) -> Array:
	var kit := RegionSites.new()
	kit.drop_meshes = true
	kit.prefab(part)
	return (kit._surface_arrays(RegionSites.part_key(part))[0][0] as Array).duplicate(true)


func _prune() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for f0: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + "/" + f0)
	var kb := PackedByteArray()
	kb.resize(1024)
	var names: Array[String] = []
	for i in 4:
		names.append("%s/%s%d.bin" % [DIR, Job.PF_PREFIX if i % 2 == 0 else Job.CACHE_PREFIX, i])
		var f := FileAccess.open(names[i], FileAccess.WRITE)
		f.store_buffer(kb)
		f.close()
		OS.delay_msec(1100)                  # dates are whole seconds
	_ok(Job.prune(4096, DIR) == 0, "F3 under its size nothing goes, however many files")
	Job._note_use(names[0], false)
	var gone := Job.prune(2048, DIR)
	_ok(gone == 2 and FileAccess.file_exists(names[0]) and not FileAccess.file_exists(names[1]) and not FileAccess.file_exists(names[2]) and FileAccess.file_exists(names[3]),
		"F3 over it the longest unused go; the oldest of all stays, this journey uses it")
	Job._used_files.erase(names[0])
	_ok(Job.prune(1024, DIR) == 1 and not FileAccess.file_exists(names[0]) and FileAccess.file_exists(names[3]), "F3 planted, not marked as used: it goes")
	DirAccess.remove_absolute(names[3])
	DirAccess.remove_absolute(DIR)


func _end() -> void:
	print("FINISHED HOUSES: %s (%d/%d)" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(0 if fails == 0 else 1)
