extends SceneTree
## Which rooms a journey has (RoomsSwitch), as a player meets it: a journey begun today has the new ones and the evening in the
## town's own hall, saves the number and opens with it; a released save, which has no number, keeps the rooms and the door it was
## played with, also when it is opened inside a new journey and the other way round.
##   godot --headless --path game --script res://tests/saves/test_two_rooms.gd [-- plant=forgets]
## Plant: a save without the number is taken for one of today's (what a wrong fallback would do); the old journey must be found out.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const Job := preload("res://world/grammar/voxel_craft_job.gd")
const OLD_SAVE := "res://tests/saves/fixtures/released/playtest-2026-12-23_slopes_f3.rlmsav.gz"

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, detail])
	fails += 0 if good else 1


func _hall(lv: LivingValley) -> Dictionary:
	for st: Dictionary in lv.world.landscape.site_plan.sites:
		if String(st["type"]) == "tavern_hall":
			return st
	return {}


## Everything that must say the same number.
func _is(lv: LivingValley, id: String, rev: int, who: String) -> void:
	var st := _hall(lv)
	var key := Job.key_of(st)
	var plain := "%s|tavern_hall|%d" % [st.get("kind", ""), int(st.get("seed", 0))]
	_ok(id, lv.session.rooms_rev == rev and RoomsSwitch.now() == rev and int(lv.journey_state().get(RoomsSwitch.KEY, -9)) == rev,
		who + ": the session, the builders' answer and what is carried to other scenes say %d" % rev, [lv.session.rooms_rev, RoomsSwitch.now()])
	_ok(id, int(st.get("rooms", 0)) == rev and key == (plain if rev == 0 else plain + "|rooms%d" % rev),
		who + ": the hall was grown for it, and its key in the craft cache says so (the old rooms' key is as it always was)", key)
	var people := ["brannoc", "pip", "mags", "tobble"].filter(func(k: String) -> bool: return lv.ai_director.residents.agent(k) != null)
	_ok(id, FlagonDoor.of(lv).own_hall() == (rev >= 1) and people.size() == (4 if rev >= 1 else 0),
		who + (": the evening is in the town's hall, with the four of the old room" if rev >= 1 else ": the Flagon's door leads to the room it always led to"), people)


func _load(lv: LivingValley, from: String) -> bool:
	DirAccess.copy_absolute(from, lv.quick_save_path())
	var ok := bool(lv.action_quick_load().get("ok", false))
	for _i in 30:
		await physics_frame
	return ok


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("two_rooms_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var old := tmp.path_join("released.rlmsav")
	var f := FileAccess.open(old, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(OLD_SAVE).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()

	_ok("TR1", RoomsSwitch.for_new() == RoomsSwitch.NEW_JOURNEYS and RoomsSwitch.NEW_JOURNEYS >= 1, "a journey begun today gets the newest rooms", RoomsSwitch.for_new())
	_ok("TR1", "rooms_rev" in RealmLauncher.JOURNEY_KEYS, "and the launcher carries the number between scenes", "")
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	_is(lv, "TR2", RoomsSwitch.NEW_JOURNEYS, "a new journey")
	_ok("TR2", bool(lv.action_quick_save().get("ok", false)), "it is saved", "")
	var mine := tmp.path_join("new_rooms.rlmsav")
	DirAccess.copy_absolute(lv.quick_save_path(), mine)
	await Lib.close(self, lv)

	# From the title: the title's own answer is the next journey's, the save's comes with the save.
	RoomsSwitch.leave()
	lv = await Lib.open(self, tmp, {"save_path": old, "mode": "load_game"})
	_ok("TR3", lv.load_failed == "", "the released save opens", lv.load_failed)
	if OS.get_cmdline_user_args().has("plant=forgets"):
		lv.session.rooms_rev = RoomsSwitch.NEW_JOURNEYS
	_is(lv, "TR3", 0, "the released save")
	_ok("TR3", bool(lv.action_quick_save().get("ok", false)), "today's game saves it", "")
	var again := tmp.path_join("released_again.rlmsav")
	DirAccess.copy_absolute(lv.quick_save_path(), again)

	# One after the other in one session, each its own.
	_ok("TR4", await _load(lv, mine), "the new journey opens inside it", "")
	_is(lv, "TR4", RoomsSwitch.NEW_JOURNEYS, "the new journey, opened inside the old one")
	_ok("TR5", await _load(lv, again), "and the old one again inside that", "")
	_is(lv, "TR5", 0, "the old journey, saved by today's game")
	await Lib.close(self, lv)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
