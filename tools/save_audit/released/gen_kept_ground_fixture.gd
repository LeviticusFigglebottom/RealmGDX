extends SceneTree
## Writes the save test_kept_ground.gd opens: a guided journey of tag playtest-2026-12-23, played and saved by that build's own code. The
## hero has walked and stands on a slope, his horse beside him, and things of his lie where the natural slopes would move the ground most.
## Copy game/tests/saves/kept_ground_lib.gd out of a newer tree and run this in a checkout of that tag, headless:
##   godot --headless --path game --script <this file> -- <kept_ground_lib.gd> <output dir>
const NAME := "playtest-2026-12-23_slopes"
const SEED := 20261223
## Hero first, then the things: where the ground of the natural slopes lies 1.66 m higher, 1.42 higher, 0.8 lower, 1.75 lower than this one.
const SPOTS: Array[Vector2] = [Vector2(-50.75, 135.75), Vector2(-88.25, -227.25), Vector2(-19.25, 124.25), Vector2(-86.25, 14.25)]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var lib: GDScript = load(args[0])
	var out := args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": SEED, "experience": {"id": "guided", "road": "guided"}})
	lv.autosave_root = out
	lv.prefs_dir = out
	lv.enable_autosave = false
	lv.quick_save_base = out.path_join("made.rlmsav")
	root.add_child(lv)
	for _i in 60:
		await physics_frame
	var a := lv.player_actor
	var from := a.global_position
	var forward := StringName("move_forward")
	if InputMap.has_action(forward):
		Input.action_press(forward)
	for _i in 180:
		await physics_frame
	if InputMap.has_action(forward):
		Input.action_release(forward)
	print("WALKED %.2f m" % a.global_position.distance_to(from))
	for k in range(1, SPOTS.size()):
		var it: ItemModel = lv.valley_gear.gear.ledger.list_items(lv.local_slot)[0]
		var s := SPOTS[k]
		print("LAID ", lv.valley_gear.gear.drop(it.item_id, lv.valley_gear._place(Vector3(s.x, lv.world.terrain_y_at(s.x, s.y), s.y))).get("ok", false))
	a.global_position = Vector3(SPOTS[0].x, lv.world.terrain_y_at(SPOTS[0].x, SPOTS[0].y) + 0.3, SPOTS[0].y)
	a.velocity = Vector3.ZERO
	var m := ValleyMounts.of(lv)
	m.grant_horse(lv.local_slot)
	m.saddle_horse(lv.local_slot)
	var hp := SPOTS[0] + Vector2(1.5, 0.5)
	m.body(lv.local_slot).place(Vector3(hp.x, lv.world.terrain_y_at(hp.x, hp.y), hp.y), 0.0)
	for _i in 90:
		await physics_frame
	var r := lv.action_quick_save()
	var raw := FileAccess.get_file_as_bytes(lv.quick_save_path())
	var f := FileAccess.open(out.path_join(NAME + "_f3.rlmsav.gz"), FileAccess.WRITE)
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	var expect := {"seed": SEED, "home_land_seed": lv.session.home_land_seed, "ground_rev": lv.session.ground_rev, "ground": lib.call(&"ground", lv),
		"places": lib.call(&"places", lv), "movables": lib.call(&"movables", lv)}
	f = FileAccess.open(out.path_join(NAME + "_expect.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(expect, "\t", true) + "\n")
	f.close()
	print("KEPT ", r.get("ok", false), " ", raw.size(), " ", expect["movables"])
	quit()
