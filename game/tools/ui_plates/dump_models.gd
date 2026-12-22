extends SceneTree
## Writes the game's own models as plain bytes for the codex's woodcuts (tools/ui_plates/engrave.py draws them; no
## window and no GPU needed). Structures and points of interest come from their builders, animals and monsters from
## their baked meshes, and the page list from the codex itself.
##
##   godot --headless --path game --script res://tools/ui_plates/dump_models.gd -- out=<folder> [beasts=<folder of .res>]
##         [only=structures,pois,beasts,pages]

const PAD := 12
const GROUND := 4                  # voxel layers of ground kept under a building

var _out := ""
var _beasts := "res://creatures/baked"
var _only: PackedStringArray = ["structures", "pois", "beasts", "pages"]


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("beasts="):
			_beasts = a.substr(7)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",", false)
	if _out == "" or DirAccess.make_dir_recursive_absolute(_out) != OK:
		print("dump_models: give out=<folder>")
		quit(2)
		return
	if "pages" in _only:
		_pages()
	if "structures" in _only:
		_structures()
	if "pois" in _only:
		_pois()
	if "beasts" in _only:
		_all_beasts()
	print("dump_models: done")
	quit(0)


func _write(name: String, info: Dictionary, blobs: Dictionary) -> void:
	for k: String in blobs:
		var f := FileAccess.open(_out.path_join("%s.%s" % [name, k]), FileAccess.WRITE)
		f.store_buffer(blobs[k])
		f.close()
	var j := FileAccess.open(_out.path_join(name + ".json"), FileAccess.WRITE)
	j.store_string(JSON.stringify(info))
	j.close()


func _pages() -> void:
	var m := WorldCodexModel.new()
	m.enable_living_pillars(true)
	var rows: Array = []
	for cid: String in m.get_chapter_order():
		for id: String in m.get_chapter_entry_ids(cid):
			var e := m.get_entry(id)
			rows.append({"id": id, "chapter": cid, "kind": e.get("kind", ""), "title": e.get("title", ""), "badge": e.get("badge_primary", ""),
				"meta": e.get("meta", {})})
	var f := FileAccess.open(_out.path_join("pages.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(rows))
	f.close()
	print("dump_models: %d pages" % rows.size())


func _volume(name: String, vol: VoxelVolume, pal: VoxelPalette, origin: Vector3i, lot: Vector3i) -> void:
	var cols: Array = []
	for i in (pal.get("_entries") as Array).size():
		cols.append(pal.color_of(i).to_html(false))
	var s := vol.get_size()
	_write(name, {"size": [s.x, s.y, s.z], "origin": [origin.x, origin.y, origin.z], "lot": [lot.x, lot.y, lot.z], "ground": GROUND, "palette": cols},
		{"vox": vol.get_data().compress(FileAccess.COMPRESSION_DEFLATE)})


func _structures() -> void:
	var types := StructureRegistry.list_types()
	for i in types.size():
		var tid: StringName = types[i]
		var lot := StructureRegistry.lot_size_for(tid)
		var origin := Vector3i(PAD, 16, PAD)
		var vol := VoxelVolume.new()
		vol.create(Vector3i(lot.x + PAD * 2, lot.y + 24, lot.z + PAD * 2))
		var pal := VoxelPalette.new(&"empty")
		StructureRegistry.build(tid, {biome = &"temperate_meadow", origin = origin}, vol, pal, 1000 + i * 37, false)
		_volume("arch_%s" % tid, vol, pal, origin, lot)
	print("dump_models: %d structures" % types.size())


func _pois() -> void:
	for pid: StringName in BacklogPoisBuilder.ALL_POIS:
		var plan := BacklogPoisBuilder.plan_for({"poi_id": pid, "seed": 77, "gore": &"low", "facing": Vector3i(0, 0, 1)}, {})
		var lot: Vector3i = plan["lot_size"]
		var origin := Vector3i(PAD, 16, PAD)
		var vol := VoxelVolume.new()
		vol.create(Vector3i(lot.x + PAD * 2, lot.y + 24, lot.z + PAD * 2))
		BacklogPoisBuilder.build(plan, vol, origin)
		_volume("poi_%s" % pid, vol, vol.get_meta(&"m4_palette"), origin, lot)


func _all_beasts() -> void:
	var n := 0
	for f: String in DirAccess.get_files_at(_beasts):
		if f.get_extension() != "res":
			continue
		var m: Resource = ResourceLoader.load(_beasts.path_join(f), "", ResourceLoader.CACHE_MODE_IGNORE)
		if m == null or not (m.get("arrays") is Array) or (m.get("arrays") as Array).is_empty():
			print("dump_models: no mesh in ", f)
			continue
		var a: Array = m.get("arrays")
		var px: Array = m.get("pixels")
		_write("beast_%s" % f.get_basename(), {"coats": m.get("coats")}, {
			"pos": _standing(m, a).to_byte_array(), "uv": (a[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array(),
			"idx": (a[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array(), "png": px[0]})
		n += 1
	print("dump_models: %d beasts" % n)


## The mesh is stored part by part, each in its own bone's space: put every vertex where the first moment of the
## standing clip has it (creature.gdshader does the same from the same rows).
func _standing(m: Resource, a: Array) -> PackedVector3Array:
	var bones := int(m.get("bone_count"))
	var names: PackedStringArray = m.get("clip_names")
	var im := Image.create_from_data(bones * 3, names.size() * CreatureLibrary.SAMPLES, false, Image.FORMAT_RGBAH, m.get("clip_rows"))
	var row := 0
	for want: String in ["idle", "stand"]:
		if names.has(want):
			row = names.find(want) * CreatureLibrary.SAMPLES
			break
	var pose: Array[Transform3D] = []
	for b in bones:
		var x := im.get_pixel(b * 3, row)
		var y := im.get_pixel(b * 3 + 1, row)
		var z := im.get_pixel(b * 3 + 2, row)
		pose.append(Transform3D(Vector3(x.r, y.r, z.r), Vector3(x.g, y.g, z.g), Vector3(x.b, y.b, z.b), Vector3(x.a, y.a, z.a)))
	var out: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in out.size():
		out[i] = pose[int(uv2[i].x + 0.5)] * out[i]
	return out
