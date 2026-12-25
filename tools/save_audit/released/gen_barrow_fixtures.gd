extends SceneTree
## Two saves a player of tag playtest-2026-12-21 could have at the barrow, made by that build's own code: the hero on the floor
## of the level passage in its mouth (there is a stair there now), his horse beside him; and the hero inside the barrow.
## Copy it into a checkout of that tag as res://_barrow_gen.gd, run it headless, take it out again:
##   godot --headless --path game --script res://_barrow_gen.gd -- --out=<dir>
const SCENE := "res://scenes/valley/living_valley.tscn"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0].substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	var lv: LivingValley = (load(SCENE) as PackedScene).instantiate() as LivingValley
	lv.apply_session_config({"seed": 4242})
	lv.autosave_root = out
	lv.prefs_dir = out
	lv.enable_autosave = false
	lv.quick_save_base = out.path_join("made.rlmsav")
	root.add_child(lv)
	for _i in 60:
		await physics_frame
	var a := lv.player_actor
	var b := lv.world.barrow_pos
	var m := ValleyMounts.of(lv)
	m.grant_horse(lv.local_slot)
	m.saddle_horse(lv.local_slot)
	m.body(lv.local_slot).place(Vector3(b.x + 1.0, b.y + 0.1, b.z + 1.5), 0.0)
	a.global_position = Vector3(b.x, b.y + 0.3, b.z + 1.5)      # a step and a half behind the arch
	for _i in 60:
		await physics_frame
	print("STANDS ", a.global_position, " on the floor ", a.is_on_floor(), "; the arch ", b, "; country ", lv.world.region != null)
	_keep(lv, out, "passage")
	lv.action_toggle_dungeon()
	for _i in 60:
		await physics_frame
	print("BELOW ", lv._in_dungeon, " ", a.global_position, " on the floor ", a.is_on_floor())
	_keep(lv, out, "below")
	quit()


func _keep(lv: LivingValley, out: String, name: String) -> void:
	var r := lv.action_quick_save()
	var raw := FileAccess.get_file_as_bytes(lv.quick_save_path())
	var f := FileAccess.open(out.path_join("playtest-2026-12-21_barrow_%s_f3.rlmsav.gz" % name), FileAccess.WRITE)
	f.store_buffer(raw.compress(FileAccess.COMPRESSION_GZIP))
	f.close()
	print("KEPT ", name, " ", r.get("ok", false), " ", raw.size())
