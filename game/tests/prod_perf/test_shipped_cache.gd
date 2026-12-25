extends SceneTree
## P1 perf: the caches shipped in the package (core/shipped_cache.gd), checked quickly (no rebake; the rebake that
## catches a stale cache is tools/ci/shipped_cache_check.sh):
##   SC01  game/shipped_cache holds a manifest of this CONTENT_VERSION, and a voxel field, craft prefabs and the
##         inn's volume
##   SC02  every file the manifest lists is there with its recorded SHA-256 and nothing else is
##   SC03  the export preset packs them (include_filter names shipped_cache/*.bin)
##   SC04  lookups: the default inn's identity finds its file; another seed or a dungeon config finds nothing (the
##         cold path), and REALM_NO_SHIPPED_CACHE turns lookups off
##   SC05  a mod: a data folder whose terrain or prefab data differs (one structure and one biome file changed)
##         gets another data key, so no field, craft or dungeon name matches a shipped file (the default inn's
##         lookup misses); with the shipped data the inn finds its file again
##   SC09  the shipped inn was made by the scripts that lie here (world/room_mark.gd): red after a change without a bake
##   SC10  the shipped houses were built by the scripts that lie here: each is named after its house and the houses' mark. A
##         loader whose builders changed refuses them and the player's own kept copy, grows the house once and keeps it
##   SC12  a mark that cannot be read refuses what is shipped (it passed for a good one until 25 December); an exported game goes by the written one
##   SC11  the houses' mark moves with a builder, the parts of other scripts that reach a house, and the voxel library; not
##         with a comment, line endings or the rest of world/. No builder takes from a script the mark leaves out
##   SC08  a room of another generator is refused and built instead; planted: an older mark, and none
##   SC06  the shipped terrain meshes read back (VoxelOverworld's reader) equal the mesher's output for the shipped
##         field, on four tiles: the format round-trips and the file matches the field it ships with
##   SC07  the inn's volume is the one its building scripts make today: built fresh here and compared byte for byte.
##         (An edit of a building script does not rename the shipped file, so without this the game goes on showing the
##         old level: the Vault's new stair and heap were in the code and nobody could have walked on them.)
##   godot --headless --path game --script res://tests/prod_perf/test_shipped_cache.gd

const ShippedT := preload("res://core/shipped_cache.gd")
const DungeonT := preload("res://scenes/dungeon/dungeon.gd")
const RoomMarkT := preload("res://world/room_mark.gd")
const JobT := preload("res://world/grammar/voxel_craft_job.gd")
const FieldT := preload("res://world/grammar/voxel_terrain_field.gd")
const MesherT := preload("res://world/grammar/voxel_terrain_mesher.gd")
const OverworldT := preload("res://world/grammar/voxel_overworld.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	var line := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


func _terrain_gate(files: Dictionary) -> void:
	var fname := ""
	var tname := ""
	for n: String in files:
		if n.begins_with("field_"):
			fname = n
		elif n.begins_with("terrain_"):
			tname = n
	var fld := FieldT.new()
	var f_ok := fname != "" and fld._cache_read(ShippedT.DIR.path_join(fname))
	var n := FieldT.TILES * FieldT.TILES
	var got: Dictionary = OverworldT._terrain_file_read(ShippedT.DIR.path_join(tname), n) if tname != "" else {}
	var same := f_ok and not got.is_empty()
	var checked: Array[int] = []
	var planted := false
	if same:
		MesherT.ensure_tables()
		planted = MesherT.build_tile(fld, 9)[Mesh.ARRAY_VERTEX] != ((got["out"] as Array)[9] as Array)[Mesh.ARRAY_VERTEX]      # the field as it is read: nothing bends yet
		fld.make_bends()                      # as VoxelTerrainField.build does after a read
		for t: int in [0, 9, 27, 63]:
			var want: Array = MesherT.build_tile(fld, t)
			var have: Array = (got["out"] as Array)[t]
			for slot: int in OverworldT.TERRAIN_SLOTS:
				var a: Variant = want[slot]
				var b: Variant = have[slot]
				if (a == null and (b == null or b.size() == 0)) or (a != null and b != null and a == b):
					continue
				same = false
			checked.append(t)
	_gate("SC06 planted", planted, "a tile of the field before its bends are made is not the shipped one", tname)
	_gate("SC06", same, "the shipped terrain meshes read back equal the mesher's output for the shipped field",
		"field=%s terrain=%s tiles %s" % [fname, tname, str(checked)])


func _run() -> void:
	var man_path := ShippedT.DIR.path_join(ShippedT.MANIFEST)
	var man: Variant = JSON.parse_string(FileAccess.get_file_as_string(man_path)) if FileAccess.file_exists(man_path) else null
	var files: Dictionary = (man as Dictionary).get("files", {}) if man is Dictionary else {}
	var kinds := {}
	for n: String in files:
		kinds[n.get_slice("_", 0)] = int(kinds.get(n.get_slice("_", 0), 0)) + 1
	_gate("SC01", man is Dictionary and int((man as Dictionary).get("content_version", -1)) == ShippedT.CONTENT_VERSION
		and kinds.has("field") and kinds.has("terrain") and kinds.has("craft") and kinds.has("dungeon"),
		"the shipped caches are there, of this content version", "kinds %s, %d bytes" % [str(kinds),
			int((man as Dictionary).get("bytes", 0)) if man is Dictionary else 0])

	var have := ShippedT.hashes_in(ShippedT.DIR)
	var bad: Array[String] = []
	for n: String in files:
		if not have.has(n):
			bad.append(n + " missing")
		elif String(have[n]) != String((files[n] as Dictionary).get("sha256", "")):
			bad.append(n + " differs")
	for n: String in have:
		if not files.has(n):
			bad.append(n + " not in the manifest")
	_gate("SC02", not files.is_empty() and bad.is_empty(), "every shipped file is listed with its hash",
		"%d files%s" % [files.size(), "" if bad.is_empty() else ": " + ", ".join(bad.slice(0, 6))])

	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	var inc := ""
	for line: String in preset.split("\n"):
		if line.begins_with("include_filter="):
			inc = line
			break
	_gate("SC03", "shipped_cache/*.bin" in inc, "the Windows preset packs them", inc)

	var cfg := DungeonSceneConfig.reference_default()
	var inn_hit := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	var other := DungeonSceneConfig.reference_default()
	other.volume_size = cfg.volume_size + Vector3i(16, 0, 0)
	var miss := ShippedT.find("dungeon", DungeonT._ship_identity(other))
	var field_miss := ShippedT.find("field", "987654|temperate_meadow|[]")
	OS.set_environment("REALM_NO_SHIPPED_CACHE", "1")
	var off := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	OS.unset_environment("REALM_NO_SHIPPED_CACHE")
	_gate("SC04", inn_hit != "" and miss == "" and field_miss == "" and off == "",
		"the default inn finds its file; anything else takes the cold path; the switch turns it off",
		"inn=%s other=%s field=%s off=%s" % [inn_hit.get_file(), miss, field_miss, off])
	_mod_gate(cfg)
	_room_gate(cfg)
	_house_gate(files)
	_mark_gate()
	_terrain_gate(files)
	_inn_gate(cfg, files)
	print("PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


## SC09: the shipped inn was made by the generator as it lies here. SC08: a room with another mark, of another generator, is refused
## and the room is built; planted: the file a careless copy leaves, the right name on an older room.
func _room_gate(cfg: DungeonSceneConfig) -> void:
	var now: String = RoomMarkT.of_sources()
	var shipped := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	_gate("SC09", now != "" and now == RoomMarkT.MARK and shipped != "", "the inn that ships is of this generator",
		"mark %s, the scripts say %s, file '%s'%s" % [RoomMarkT.MARK, now, shipped.get_file(),
			"" if now == RoomMarkT.MARK and shipped != "" else "; STALE, rebake with tools/ci/shipped_cache_check.sh --write"])
	var planted: String = RoomMarkT.mark_of(func(p: String) -> String:
		return FileAccess.get_file_as_string(p) + ("\nconst PLANTED := 1\n" if p.ends_with("dungeon_inn.gd") else ""))
	var said: String = RoomMarkT.mark_of(func(p: String) -> String:
		return FileAccess.get_file_as_string(p) + ("\n# only a word\n" if p.ends_with("dungeon_inn.gd") else ""))
	var cut: String = RoomMarkT.mark_of(func(p: String) -> String:
		return FileAccess.get_file_as_string(p) + ("\nint planted = 1;\n" if p.ends_with(".cpp") else ""))
	var ends: String = RoomMarkT.mark_of(func(p: String) -> String: return FileAccess.get_file_as_string(p).replace("\r", "").replace("\n", "\r\n"))
	var plan := cfg.build_dungeon_plan()
	var id: String = DungeonT._ship_identity(cfg)
	var path := OS.get_user_data_dir().path_join("planted_room.bin")
	var vol := DungeonBuilder.new(plan)
	vol.volume.create(plan.size)
	var data := vol.volume.get_data()
	var took := {}
	for key: String in [id, id.replace(RoomMarkT.MARK, "an older mark"), id.get_slice("|room", 0)]:
		DungeonT._write_volume(path, key, data.size(), data.compress(FileAccess.COMPRESSION_ZSTD), {})
		took[key] = DungeonT._read_volume(path, id, DungeonBuilder.new(plan), plan)
	DirAccess.remove_absolute(path)
	_gate("SC08", took.values() == [true, false, false] and planted != now and said == now and cut != now and ends == now, "a room of another generator is refused",
		"taken %s; one line more in dungeon_inn.gd gives %s, a comment more %s; one more in the voxel library %s, other line endings %s (%d library files)" % [took.values(), planted, said, cut, ends, RoomMarkT.library_files().size()])


func _house_gate(files: Dictionary) -> void:
	var now: String = RoomMarkT.of_sources(true)
	var houses := {}
	var old: Array[String] = []
	for n: String in files:
		if n.begins_with("craft_"):
			var of := String((files[n] as Dictionary).get("of", ""))
			var w := of.split("|")
			if w.size() == 3 and n == ShippedT.file_name("craft", JobT.ship_identity(w[0], int(w[1]), now)):
				houses[n] = {"id": "h", "kind": "structure", "type": w[0], "seed": int(w[1])}
			else:
				old.append(n)
	_gate("SC10", now != "" and now == RoomMarkT.HOUSES and not houses.is_empty() and old.is_empty(), "the houses that ship are of these builders",
		"mark %s, the scripts say %s, %d houses, %d of other builders%s" % [RoomMarkT.HOUSES, now, houses.size(), old.size(),
			"" if now == RoomMarkT.HOUSES and old.is_empty() else "; STALE, rebake with tools/ci/shipped_cache_check.sh --write"])
	var st: Dictionary = houses.values()[0] if not houses.is_empty() else {"id": "h", "kind": "structure", "type": "tavern", "seed": 1}
	DirAccess.make_dir_recursive_absolute(JobT.CACHE_DIR)          # as VoxelCraftJob.start() does; _grow() by itself keeps nothing without it
	var hits := {}
	var kept: Array[String] = []
	var real: Dictionary = RoomMarkT._found.duplicate()
	for step: String in ["as it lies", "a builder changed", "the same again"]:
		if step == "a builder changed":
			RoomMarkT._found[true] = "planted"
		var job := JobT.new()
		job.craft = JobT.Craft.new()
		job._src_hash = JobT._sources_hash()
		var path := job._cache_path(String(st["type"]), int(st["seed"]))
		if step != "the same again" and FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		job._specs = [st]
		job.keys = [JobT.key_of(st)]
		job.built.resize(1)
		job._grow(0)
		hits[step] = job.cache_hits
		kept.append(path)
	# a chain that gives no mark: nothing shipped is taken and no copy kept, unless the game carries no sources at all
	RoomMarkT._found = {true: "", false: ""}
	var none := [RoomMarkT.current(), RoomMarkT.houses_current(), JobT._sources_hash()]
	RoomMarkT._found = real
	_gate("SC12", none == [false, false, ""] and RoomMarkT.may_ship("", "a", false) and not RoomMarkT.may_ship("", "a", true) and not RoomMarkT.may_ship("b", "a", true) and RoomMarkT.may_ship("a", "a", true),
		"an empty mark never counts as good", "room %s, houses %s, own copies' key '%s'" % none)
	for p: String in kept:
		DirAccess.remove_absolute(p)
	_gate("SC10", hits["as it lies"] == (0 if houses.is_empty() else 1) and hits["a builder changed"] == 0 and hits["the same again"] == 1 and kept[0] != kept[1] and kept[1] == kept[2],
		"a changed builder refuses the shipped house and the player's own copy, which is grown once", "%s of %s|%d" % [hits, st["type"], st["seed"]])


func _mark_gate() -> void:
	var now: String = RoomMarkT.of_sources(true)
	var mark := func(ending: String, more: String) -> String:
		return RoomMarkT.houses_of(func(p: String) -> String: return RoomMarkT.read_file(p) + (more if p.ends_with(ending) else ""))
	var line := "\nconst PLANTED := 1\n"
	var moved := [mark.call("m4_structure_builder.gd", line), mark.call("cottage_grammar.gd", line), mark.call("poi_canvas.gd", line),
		mark.call(".cpp", "\nint planted = 1;\n"), RoomMarkT.houses_of(func(p: String) -> String:
			return RoomMarkT.read_file(p).replace("BRIDGE_CROWN_Y := ", "BRIDGE_CROWN_Y := 1.0 + ").replace("for g in 2:", "for g in 1:") if not p.ends_with("voxel_craft.gd") else RoomMarkT.read_file(p))]
	var still := [mark.call("m4_structure_builder.gd", "\n# only a word\n"), mark.call("region_pager.gd", line), mark.call("dungeon_inn.gd", line),
		mark.call("valley_landscape_builder.gd", line), RoomMarkT.houses_of(func(p: String) -> String: return RoomMarkT.read_file(p).replace("\r", "").replace("\n", "\r\n"))]
	_gate("SC11", now != "" and moved.all(func(m: String) -> bool: return m != now and m != "") and still.all(func(m: String) -> bool: return m == now),
		"the houses' mark moves with what builds them and with nothing else", "%s; moved %s, still %s" % [now, moved, still])
	var tools: Array = Array(DirAccess.get_directories_at("res://themes")).map(func(d: String) -> String: return "res://themes/%s/%s_ops.gd" % [d, d]).filter(func(f: String) -> bool: return FileAccess.file_exists(f))
	_gate("SC11", tools.size() >= 2 and tools.all(func(f: String) -> bool: return RoomMarkT.NOT_FOLLOWED.get(f, []) == ["*"]) and mark.call("steampunk_ops.gd", line) != now, "the tools of every theme's buildings count", str(tools))
	var texts: Dictionary = RoomMarkT.texts_of(RoomMarkT.read_file, RoomMarkT.HOUSES_FIRST, RoomMarkT.NOT_FOLLOWED)
	var loose := _taken(texts)
	texts["planted"] = "\tvar w := SettlementCity.wall_height(3)      # words: SettlementDoors.nothing"
	_gate("SC11", texts.size() > 30 and loose.is_empty() and _taken(texts) == ["planted: SettlementCity.wall_height"], "no builder takes from a script the mark leaves out",
		"%d scripts; %s; planted: %s" % [texts.size() - 1, loose, _taken(texts)])


## What the houses' scripts take from one that NOT_FOLLOWED cuts off and does not name there. (The data's readers may be asked
## for anything: the data is in the key.)
func _taken(texts: Dictionary) -> Array[String]:
	var cut := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var p := String(c["path"])
		if RoomMarkT.NOT_FOLLOWED.has(p) and not (RoomMarkT.NOT_FOLLOWED[p] as Array).has("*") and not p.get_file() in ["data_packs.gd", "data_root.gd", "theme_data.gd"]:
			cut[String(c["class"])] = RoomMarkT.NOT_FOLLOWED[p]
	var words := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"|#.*")
	var use := RegEx.create_from_string("\\b([A-Z]\\w+)\\.(\\w+)")
	var out: Array[String] = []
	for p: String in texts:
		for l: String in String(texts[p]).split("\n"):
			for m: RegExMatch in use.search_all(words.sub(l, "", true)):
				if cut.has(m.get_string(1)) and not (cut[m.get_string(1)] as Array).has(m.get_string(2)):
					out.append("%s: %s" % [p.get_file(), m.get_string()])
	return out


## SC07. The rebake of everything is test_shipped_cache_fresh; this one is short enough to run after every edit.
func _inn_gate(cfg: DungeonSceneConfig, files: Dictionary) -> void:
	var fname := ShippedT.file_name("dungeon", DungeonT._ship_identity(cfg))
	var out := OS.get_user_data_dir().path_join("shipped_inn_now")
	var t0 := Time.get_ticks_msec()
	OS.set_environment("REALM_BAKE_SHIPPED", out)
	DungeonT._generate_builder(cfg, true)
	OS.unset_environment("REALM_BAKE_SHIPPED")
	var now := FileAccess.get_sha256(out.path_join(fname))
	var shipped := String((files.get(fname, {}) as Dictionary).get("sha256", ""))
	_rm_tree(out)
	_gate("SC07", now != "" and now == shipped, "the shipped inn is what its building scripts make today",
		"%s, built in %.1f s%s" % [fname, (Time.get_ticks_msec() - t0) / 1000.0, "" if now == shipped
			else "; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write"])


## SC05: copies the generators' data folders to user://, changes one structure and one biome file as a mod would,
## points DataRoot there, and looks the default items up again.
func _mod_gate(cfg: DungeonSceneConfig) -> void:
	var src := DataRoot.dir()
	var dst := OS.get_user_data_dir().path_join("shipped_mod_data")
	_rm_tree(dst)
	for sub: String in ShippedT.DATA_DIRS:
		_copy_tree(src.path_join(sub), dst.path_join(sub))
	for sub: String in ["config", "surfacing"]:
		_copy_tree(src.path_join(sub), dst.path_join(sub))
	var before_inn := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	var changed := 0
	for rel: String in ["structures/_index.json", "biomes/_index.json"]:
		var p := dst.path_join(rel)
		var txt := FileAccess.get_file_as_string(p)
		if txt == "":
			continue
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(txt + "\n")   # a mod's edit: the same rows plus a byte
		f.close()
		changed += 1
	DataRoot.reset(dst)
	ShippedT.reset_data_key()
	var mod_inn := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	# Every name (field, craft, dungeon) carries the data key, so a different key misses every shipped file.
	var mod_names_hit := ShippedT.hashes_in(ShippedT.DIR).has(ShippedT.file_name("dungeon", DungeonT._ship_identity(cfg)))
	var mod_key := ShippedT.data_key()
	DataRoot.reset("")
	ShippedT.reset_data_key()
	var back_inn := ShippedT.find("dungeon", DungeonT._ship_identity(cfg))
	_rm_tree(dst)
	_gate("SC05", changed == 2 and before_inn != "" and mod_inn == "" and back_inn == before_inn and not mod_names_hit
		and mod_key != ShippedT.data_key(),
		"a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again",
		"changed %d files, inn before=%s mod=%s back=%s, data key %s -> %s" % [changed, before_inn.get_file(),
			mod_inn, back_inn.get_file(), ShippedT.data_key().substr(0, 8), mod_key.substr(0, 8)])


func _copy_tree(a: String, b: String) -> void:
	var d := DirAccess.open(a)
	if d == null:
		return
	DirAccess.make_dir_recursive_absolute(b)
	for f: String in d.get_files():
		DirAccess.copy_absolute(a.path_join(f), b.path_join(f))
	for s: String in d.get_directories():
		_copy_tree(a.path_join(s), b.path_join(s))


func _rm_tree(p: String) -> void:
	var d := DirAccess.open(p)
	if d == null:
		return
	for f: String in d.get_files():
		DirAccess.remove_absolute(p.path_join(f))
	for s: String in d.get_directories():
		_rm_tree(p.path_join(s))
	DirAccess.remove_absolute(p)
