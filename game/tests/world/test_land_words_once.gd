extends SceneTree
## The words for the lands (data/world/land_words.json) are read once, however often they are asked for: the map of a new journey asks
## fourteen thousand times, and read each time that was seconds on the way into every new journey.
##   LW1  drawing the map reads the words once at most, and what is said is what stands in the file
##   LW2  the map drawn from kept words is the map drawn from words just read
##   LW3  a pack that changes them is heard at once, and so is its going
##   godot --headless --path game --script res://tests/world/test_land_words_once.gd

const LandOf := preload("res://world/region/land_of.gd")

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


func _draw(s: ValleySession, seed_v: int) -> Array:
	var c := CartographySim.new(seed_v, 1440, 310)
	var was := DataRoot.files_read
	var t := Time.get_ticks_msec()
	c.sync_from_chronicle(s.chronicle, LandOf.told(s))
	return [c.state_hash(), DataRoot.files_read - was, Time.get_ticks_msec() - t]


func _run() -> void:
	for seed_v: int in [1, 6]:
		var s := ValleySession.new()
		s.boot({"seed": seed_v, "player_slots": [0], "jump_in_year": 0})
		_draw(s, seed_v)                          # what else is read once a run is read now
		LandOf.words()
		var kept := _draw(s, seed_v)
		DataRoot.forget_shared()
		var anew := _draw(s, seed_v)
		print("MAP seed %d climate '%s' digest %s, %d ms" % [seed_v, LandOf.told(s).get("climate", "(none)"), kept[0], kept[2]])
		_ok("LW1", String(LandOf.told(s).get("climate", "")) != "" and int(kept[1]) < 300 and int(anew[1]) < 300, "seed %d: the map reads %d files, %d when the words are not there yet" % [seed_v, kept[1], anew[1]])
		_ok("LW2", kept[0] == anew[0], "seed %d: the same map" % seed_v)
		s.release()
	_ok("LW1", LandOf.words() == DataRoot.load_core_json(LandOf.WORDS_REL), "what is said is what stands in the file")
	var dir := OS.get_user_data_dir().path_join("test_land_words_once/words_pack")
	_write(dir.path_join("pack.json"), {"format": "realm-pack/1", "id": "words_pack", "name": "Temp", "version": "0.1.0"})
	_write(dir.path_join("data").path_join(LandOf.WORDS_REL), {"planted_by_a_pack": 7})
	var before := LandOf.words()
	DataPacks.configure({"pack_dirs": [dir]})
	var heard := LandOf.words().has("planted_by_a_pack")
	DataPacks.reset()
	_ok("LW3", heard and LandOf.words() == before, "a pack's words are heard: %s; without it the old ones: %s" % [heard, LandOf.words() == before])
	print("LAND WORDS: %d failed" % fails)
	quit(mini(fails, 1))


func _write(path: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
