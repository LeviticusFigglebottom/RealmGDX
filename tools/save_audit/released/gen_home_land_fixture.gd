extends SceneTree
## Writes the save test_home_land.gd reads: a journey of seed 7 as the game was before Belorgard had one ground in every journey
## (b0ed02156, 2026-12-22). Run it inside a checkout of that commit, with game/tests/saves/home_land_lib.gd copied in:
##   godot --headless --path game --script ../tools/save_audit/released/gen_home_land_fixture.gd -- <output dir>

const Lib := preload("res://tests/saves/home_land_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var tmp := OS.get_user_data_dir().path_join("home_land_make")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": 7})
	# A little off the road, on a slope: where another ground would show at once.
	var best := lv.player_actor.global_position
	var steep := 0.0
	for i in 24:
		var p := best + Vector3(cos(i * TAU / 24.0), 0.0, sin(i * TAU / 24.0)) * 60.0
		var s := absf(lv.world.ground_y_at(p.x + 1.0, p.z) - lv.world.ground_y_at(p.x - 1.0, p.z))
		if s > steep and s < 0.8:
			steep = s
			best = p
	lv.player_actor.global_position = Vector3(best.x, lv.world.ground_y_at(best.x, best.z) + 0.05, best.z)
	for _i in 60:
		await physics_frame
	var res := lv.action_quick_save()
	var f := FileAccess.open(out.path_join("home_land_seed7_f3.rlmsav.gz"), FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(lv.quick_save_path()).compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	f = FileAccess.open(out.path_join("home_land_seed7_expect.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(Lib.facts(lv), "\t", true) + "\n")
	f.close()
	print("MADE ", res.get("ok", false), " ", Lib.facts(lv))
	for sd: int in [1, 7]:              # the load of today, to compare with
		await Lib.close(self, lv)
		var t := Time.get_ticks_msec()
		lv = await Lib.open(self, tmp, {"seed": sd})
		print("TODAY seed %d: %d ms, field %s %d ms" % [sd, Time.get_ticks_msec() - t, lv.world.landscape.voxel_field.source_key, lv.world.landscape.voxel_field.build_ms])
	quit()
