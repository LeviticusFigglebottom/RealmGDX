extends SceneTree
## Tables that are asked for hundreds of times are read from the disk once, and other data is still heard.
##   RO1  land words, a land's own file, the laws, a people's leanings, a people's names, the flora's table: asked two hundred times, read
##        once at most, and what is said is what stands in the file
##   RO2  sixteen threads ask for the flora's table at once: read once
##   RO3  a pack that changes the laws, the land words and a people's names is heard at once, and so is its going
##   RO4  the key of the grown buildings: made once a run, the same as made anew; with a pack another one, without it the old one
##   godot --headless --path game --script res://tests/world/test_read_once.gd

const Flora := preload("res://world/foliage/biome_flora_set.gd")
const Craft := preload("res://world/grammar/voxel_craft_job.gd")
const Names := preload("res://people/hamlet_people.gd")
const People := preload("res://people/people_data.gd")
const LandOf := preload("res://world/region/land_of.gd")

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


func _asks() -> Dictionary:
	return {
		"land words": func() -> Variant: return LandOf.words(),
		"a land": func() -> Variant: return [LandOf.said_of("temperate_meadow"), LandOf.name_of("temperate_meadow")],
		"laws": func() -> Variant: return RealmLaws.doc(),
		"leanings": func() -> Variant: return RealmLaws.bias_of("hearthfolk"),
		"names": func() -> Variant: return Names._rules("hearthfolk"),
		"flora": func() -> Variant: return Flora.new().data,
	}


func _run() -> void:
	var asks := _asks()
	for k: String in asks:
		DataRoot.forget_shared()
		var first: Variant = (asks[k] as Callable).call()
		var was := DataRoot.files_read
		var same := true
		for i in 200:
			same = same and hash((asks[k] as Callable).call()) == hash(first)
		_ok("RO1", same and DataRoot.files_read - was == 0, "%s: asked 200 times more, %d files read" % [k, DataRoot.files_read - was])
	_ok("RO1", LandOf.words() == DataRoot.load_core_json(LandOf.WORDS_REL) and RealmLaws.doc() == DataRoot.load_core_json(RealmLaws.DATA_REL)
		and Flora.new().data == DataRoot.load_core_json(Flora.REL), "what is kept is what stands in the files")

	DataRoot.forget_shared()
	var was2 := DataRoot.files_read
	var sizes := PackedInt32Array()
	sizes.resize(16)
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void: sizes[i] = Flora.new().variants.size(), 16, 16)
	WorkerThreadPool.wait_for_group_task_completion(g)
	_ok("RO2", DataRoot.files_read - was2 == 1 and sizes.count(sizes[0]) == 16 and sizes[0] > 5, "sixteen sets of %d plants, %d files read" % [sizes[0], DataRoot.files_read - was2])

	# ---- a pack, made here
	var key0 := Craft._sources_hash()
	var t := Time.get_ticks_usec()
	var key1 := Craft._sources_hash()
	var again := Time.get_ticks_usec() - t
	var anew := Craft._read_sources()
	_ok("RO4", key0 != "" and key0 == key1 and key0 == anew and again < 5000, "the same key; asked again it took %.2f ms" % (again / 1000.0))
	var laws: Dictionary = (DataRoot.load_core_json(RealmLaws.DATA_REL) as Dictionary).duplicate(true)
	var words0 := LandOf.words()
	var fam0: Variant = (Names._rules("hearthfolk")["rules"] as Dictionary)["family"]
	var dir := OS.get_user_data_dir().path_join("test_read_once/once_pack")
	_write(dir.path_join("pack.json"), {"format": "realm-pack/1", "id": "once_pack", "name": "Temp", "version": "0.1.0"})
	_write(dir.path_join("data").path_join(RealmLaws.DATA_REL), {"planted_by_a_pack": 7})
	_write(dir.path_join("data").path_join(LandOf.WORDS_REL), {"planted_by_a_pack": 7})
	_write(dir.path_join("data/cultures/hearthfolk.json"), {"names": {"planted_by_a_pack": 7}, "law": {"policy_bias": {"planted_by_a_pack": 7}}})
	_write(dir.path_join("data").path_join(DataPacks.theme_rel("cultures/hearthfolk.json")), {"names": {"planted_by_a_pack": 7}})
	DataPacks.configure({"pack_dirs": [dir]})
	People._cache.clear()
	var heard := {"laws": RealmLaws.doc().has("planted_by_a_pack"), "words": LandOf.words().has("planted_by_a_pack"),
		"leanings": RealmLaws.bias_of("hearthfolk").has("planted_by_a_pack"), "names": Names._rules("hearthfolk").has("planted_by_a_pack")}
	var key2 := Craft._sources_hash()
	DataPacks.reset()
	People._cache.clear()
	var gone: bool = RealmLaws.doc() == laws and LandOf.words() == words0 and not RealmLaws.bias_of("hearthfolk").has("planted_by_a_pack") \
		and (Names._rules("hearthfolk")["rules"] as Dictionary)["family"] == fam0 and not Names._rules("hearthfolk").has("planted_by_a_pack")
	_ok("RO3", not heard.values().has(false) and gone, "a pack is heard %s, and its going: %s" % [heard, gone])
	_ok("RO4", key2 != key0 and key2 != "" and Craft._sources_hash() == key0, "with a pack another key, without it the old one")
	print("READ ONCE: %d failed" % fails)
	quit(mini(fails, 1))


func _write(path: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
