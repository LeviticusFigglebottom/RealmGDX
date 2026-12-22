extends SceneTree
## The caches that workers share, asked for the first time by 8 threads at once: nobody crashes, and all get the same answer.
## (DataRoot.dir() without its lock died here, and in 3 of 6 loads of the home valley's ground: every plant worker was its first caller.)
##   godot --headless --path game --script res://tests/prod_perf/test_first_calls.gd [-- only=<name>]
## Without DataRoot's lock this fails every time (5 of 5). All eight begin together and go on asking while others still fill the cache:
## asked once each, the test passed on the tree that crashed.
## A crash is a failure too: the name printed last (`ask ...`) is the cache that died,
## or whose first callers wait for the main thread while it waits for them.

const PropBaker := preload("res://world/prop_baker.gd")
const THREADS := 8
const ASKING_USEC := 3000

var fails := 0


func _initialize() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	var culture := CultureDress.people_cultures()[0]
	var kind := ""
	for f: String in DirAccess.get_files_at(DataRoot.path("creatures")):
		if f.ends_with(".json") and not f.begins_with("_"):
			kind = f.get_basename()
			break
	# [name, forget it, ask for it (what it answers, as something that can be compared), rounds]
	var asks: Array = [
		["DataRoot.dir", DataRoot.clear_cache, DataRoot.dir, 400],
		["AiData.load_doc", AiData.clear_cache, func() -> int: return AiVoxelModels.doc().hash(), 20],
		["CombatData.file", func() -> void: CombatData._cache.clear(), func() -> int: return CombatData.combat("weapons").hash(), 20],
		["WeaponLoadoutController", func() -> void: WeaponLoadoutController._data_loaded = false, func() -> String:
			WeaponLoadoutController._ensure_data_loaded()
			return "%d %d" % [WeaponLoadoutController._weapons_ordered.size(), WeaponLoadoutController._shields_by_id.size()], 20],
		["CreatureSpec", CreatureSpec.clear_cache, func() -> int: return CreatureSpec.load_species(kind).hash(), 20],
		["PeopleData.data", func() -> void: PeopleData._cache.clear(), func() -> int: return hash(PeopleData.data("dialogue/deed_surfacing.json")), 20],
		["CultureDress", func() -> void: CultureDress.set_dir(""), func() -> int: return CultureDress.get_culture(culture).hash() + CultureDress.people_cultures().size(), 20],
		["VillagerPalette.shared", func() -> void: VillagerPalette._shared = null, func() -> int: return VillagerPalette.shared().get_instance_id(), 60],
		["VoxelGear.data", func() -> void: VoxelGear._data = {}, func() -> int: return VoxelGear.data().size(), 6],
		["RigBake weights", func() -> void: RigBake._weights = PackedFloat32Array(), func() -> int:
			var w := RigBake._unit_weights(300 + 100 * (OS.get_thread_caller_id() % 7))
			for i in w.size():
				if w[i] != (1.0 if i % 4 == 0 else 0.0):
					return -1
			return 1, 200],
		["RigBake.material", func() -> void: RigBake._material = null, func() -> int: return RigBake.material().get_instance_id(), 100],
		["PropBaker.material", func() -> void: PropBaker._material = null, func() -> int: return PropBaker.material().get_instance_id(), 100],
		["SiteDungeonPlanner.theme_kinds", func() -> void: SiteDungeonPlanner._theme_cache = {}, func() -> int: return SiteDungeonPlanner.theme_kinds().hash(), 20],
		["RealmKnobs", func() -> void: RealmKnobs._defaults = {}, func() -> int: return RealmKnobs._schema_defaults().hash(), 10],
		["SaveGame.crc32", func() -> void: SaveGame._crc_table = PackedInt64Array(), func() -> int: return SaveGame.crc32("a journey".to_utf8_buffer()), 200],
		["GearCatalog.doc", func() -> void: GearCatalog._doc = {}, func() -> int: return GearCatalog.doc().hash(), 20],
	]
	for a: Array in asks:
		if only == "" or String(a[0]).contains(only):
			_hammer(String(a[0]), a[1], a[2], int(a[3]))
	print("FIRST CALLS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)


func _hammer(what: String, forget: Callable, ask: Callable, rounds: int) -> void:
	print("ask %s" % what)
	forget.call()
	var right: Variant = ask.call()
	var each := what.contains(".shared") or what.contains(".material")      # made anew every round: only equal among the eight
	var wrong := 0
	var odd: Array[int] = []
	odd.resize(THREADS)
	for r in rounds:
		forget.call()
		var got: Array = []
		got.resize(THREADS)
		var threads: Array[Thread] = []
		var at := Time.get_ticks_usec() + 1500      # all eight begin in the same microsecond, and go on asking while others still fill it
		for i in THREADS:
			var t := Thread.new()
			t.start(func() -> void:
				while Time.get_ticks_usec() < at:
					pass
				var first: Variant = ask.call()
				var differs := 0
				while Time.get_ticks_usec() < at + ASKING_USEC:
					if ask.call() != first:
						differs += 1
				got[i] = first
				odd[i] += differs)
			threads.append(t)
		for t: Thread in threads:
			t.wait_to_finish()
		for i in THREADS:
			if got[i] != (got[0] if each else right):
				wrong += 1
	for n: int in odd:
		wrong += n
	if wrong > 0 or typeof(right) == TYPE_NIL:
		fails += 1
	print("%s %s: %d rounds of %d first callers, %d wrong answers" % ["ok  " if wrong == 0 and typeof(right) != TYPE_NIL else "FAIL", what, rounds, THREADS, wrong])
