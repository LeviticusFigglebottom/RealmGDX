extends SceneTree
## The published builds of 21 and 23 December wrote these journeys (tests/saves/fixtures/released): loaded today, the map opens on them.
##   MO1  the save loads and the map opens by its own key
##   MO2  the hero is on the chart where he stands, and the words name the place
##   MO3  those builds kept no map knowledge: what he sees about him is drawn, and a new pin holds
##   godot --headless --path game --script res://tests/ui/test_map_old_save.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Source := preload("res://ui/map/chart_source.gd")
const Goal := preload("res://quests/quest_goal.gd")
const FIX := "res://tests/saves/fixtures/released/%s.rlmsav.gz"
const SAVES := {"playtest-2026-12-21_valley_f3": 523380, "playtest-2026-12-23_slopes_f3": 1}      # and the hour each was written, or a later one


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _go() -> void:
	var u: Object = U.new("map_old_save")
	for save: String in SAVES:
		await _open(u, save)
	quit(u.finish())


func _open(u: Object, save: String) -> void:
	var d := OS.get_user_data_dir().path_join("map_old_save").path_join(save)
	DirAccess.make_dir_recursive_absolute(d)
	var p := d.path_join("old.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX % save).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	var v := (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.quick_save_base = d.path_join("quick.rlmsav")
	v.apply_session_config({"mode": "load_game", "save_path": p, "seed": 4242, "enable_autosave": false, "saves_root": d, "prefs_dir": d})
	root.add_child(v)
	await _frames(30)
	u.check(v.session != null and int(v.session.chronicle.call(&"get_tick")) >= int(SAVES[save]), "MO1: the old journey is loaded, at its own hour (" + save + ")", v.session.chronicle.call(&"get_tick") if v.session != null else -1)
	for ev: InputEvent in InputMap.action_get_events(&"open_map"):
		if ev is InputEventKey:
			for down: bool in [true, false]:
				var k := (ev as InputEventKey).duplicate() as InputEventKey
				k.pressed = down
				root.push_input(k)
				await _frames(2)
			break
	await _frames(20)
	var page := v.hud_orchestrator.screens_host.map_screen
	u.check(v.hud_orchestrator.is_screens_open() and page.is_visible_in_tree(), "MO1: the map opens by its key (" + save + ")")
	var at := Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)
	var chart: Dictionary = page.get(&"_chart")
	u.check(not (chart.get("hero", {}) as Dictionary).is_empty() and (chart["hero"]["at"] as Vector2).distance_to(at) < 1.0, "MO2: he is on the chart where he stands (" + save + ")", [chart.get("hero", {}), at])
	u.check(page.where_words() != "", "MO2: and it says where (" + save + ")", page.where_words())
	u.check(MapKnowledge.of(v.session).is_revealed(0, at.x, at.y), "MO3: the ground about him is drawn (" + save + ")")
	Source.set_pin(v, 0, Vector2(40, 60), "")
	u.check(not Goal.pin(v, 0).is_empty(), "MO3: a new pin holds (" + save + ")", Goal.pin(v, 0))
	v.prepare_for_teardown()
	v.queue_free()
	await _frames(4)
