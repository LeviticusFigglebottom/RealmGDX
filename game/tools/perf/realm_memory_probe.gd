extends SceneTree
## P1 perf (round five): is wave7_perf P24's static memory left after the four realms a leak or a one-time cost?
## The same four round trips through RealmLauncher (start_world_from_config -> return_to_menu), done twice; static
## memory at the menu after each. A leak grows again on the second pass; a one-time cost (compiled scripts, data and
## mesh caches) does not.
##   godot --headless --path game --script res://tools/perf/realm_memory_probe.gd

const LauncherScript := preload("res://scenes/launcher.gd")


func _initialize() -> void:
	call_deferred(&"_run")


func _mb() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0


func _frames(n: int) -> void:
	for i in n:
		await process_frame


const STATICS := [
	["res://ui/kit/hud_layout.gd", "_cards"], ["res://dialogue/ui/bark_label.gd", "_active"],
	["res://dialogue/ui/bark_label.gd", "_by_speaker"], ["res://combat/ranged_arrow_projectile.gd", "_lodged_pool"],
	["res://world/grammar/craft_cell_patch.gd", "_queue"], ["res://actors/player/mouse_capture_owner.gd", "_pending"],
	["res://core/commands/command_ops.gd", "_extra"], ["res://rig/gear/gear_layers.gd", "_slot_kits"],
	["res://ui/screens/hub_page.gd", "_culture_pages"], ["res://ui/screens/hub_page.gd", "_compact"],
	["res://ui/kit/ui_art.gd", "_tex"], ["res://ui/kit/ui_art.gd", "_themes"], ["res://creatures/creature_library.gd", "_models"],
	["res://ai/models/ai_voxel_models.gd", "_meshes"], ["res://actors/critters/critter_rig.gd", "_skin_cache"],
	["res://world/foliage/organic_prop_materials.gd", "_cache"], ["res://world/foliage/organic_prop_materials.gd", "_foliage_cache"],
	["res://people/creator/hero_look.gd", "_slot_creators"], ["res://ui/kit/player_words.gd", "_names"],
	["res://scenes/valley/valley_mounts.gd", "_stable_boxes"], ["res://people/villagers/culture_dress.gd", "_cache"],
	["res://people/villagers/culture_dress.gd", "_people_cache"], ["res://world/structures/m4_biome_data.gd", "_cache"],
	["res://world/grammar/cottage_grammar.gd", "_data_cache"], ["res://scenes/dungeon/dungeon.gd", "_gen_pre"],
	["res://scenes/dungeon/dungeon.gd", "_gen_key_memo"], ["res://core/load_trace.gd", "idle"], ["res://core/load_trace.gd", "spans"],
	["res://world/interiors/interior_kit_assembler.gd", "_vocab_cache"], ["res://audio/world_audio_bridge.gd", "_biome_family_cache"],
]


func _statics() -> String:
	var out: PackedStringArray = []
	for s: Array in STATICS:
		var scr: Script = load(String(s[0]))
		var v: Variant = scr.get(StringName(s[1])) if scr != null else null
		var n := (v as Array).size() if v is Array else ((v as Dictionary).size() if v is Dictionary else -1)
		out.append("%s.%s=%d" % [String(s[0]).get_file().get_basename(), s[1], n])
	return " ".join(out)


## RefCounted members of `o` (and of its RefCounted and child-node members, `depth` levels down), held weakly.
func _collect(o: Object, path: String, refs: Dictionary, depth: int) -> void:
	for pr: Dictionary in o.get_property_list():
		if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = o.get(pr["name"])
		if not (v is Object) or not is_instance_valid(v):
			continue
		var key := path + "." + String(pr["name"])
		if v is RefCounted and not (v is Resource and (v as Resource).resource_path != ""):
			if refs.has(key):
				continue
			refs[key] = weakref(v)
		if depth > 0 and (v is RefCounted or v is Node):
			_collect(v, key, refs, depth - 1)


func _label(o: Object) -> String:
	if o == null:
		return "null"
	return String((o.get_script() as Script).resource_path).get_file() if o.get_script() != null else o.get_class()


func _run() -> void:
	if OS.get_environment("REALM_MEM_LAND") != "":   # the valley's landscape alone (field, site plan, craft), n times
		var b0 := _mb()
		for k in 3:
			var land := ValleyLandscapeBuilder.new()
			land.prepare(4242, &"temperate_meadow", OS.get_environment("REALM_MEM_LAND") == "craft")
			if land.craft_job != null:
				land.craft_job.wait()
			var live := _mb()
			land = null
			await _frames(4)
			print("REALM_MEM land %d: live %.1f MB, after %.1f MB (%+.1f over base), objects %d" % [k + 1, live, _mb(),
				_mb() - b0, Performance.get_monitor(Performance.OBJECT_COUNT)])
		quit(0)
		return
	var tmp := OS.get_user_data_dir().path_join("realm_memory_probe")
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	var launcher: RealmLauncher = LauncherScript.new()
	launcher.prefs_dir = tmp.path_join("prefs")
	launcher.saves_root = tmp.path_join("saves")
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	root.add_child(launcher)
	await _frames(4)
	launcher.run_boot_check()
	await _frames(4)
	var base := _mb()
	print("REALM_MEM base %.1f MB" % base)
	var cfgs: Array = [
		{"scene": RealmLauncher.SCENE_VALLEY, "seed": 4242, "jump_in_year": 50, "enable_autosave": false, "slot": 0},
		{"scene": RealmLauncher.SCENE_HAMLET, "seed": 1, "preset": "old_empire", "build_visual_meshes": false, "slot": 0},
		{"scene": RealmLauncher.SCENE_INN, "preset": "sellsword", "slot": 0},
		{"scene": RealmLauncher.SCENE_DUNGEON, "slot": 0},
	]
	if OS.get_environment("REALM_MEM_ONLY") != "":   # one scene, n visits, then exit (run --verbose to list what leaked)
		var only := OS.get_environment("REALM_MEM_ONLY")
		cfgs = cfgs.filter(func(c: Dictionary) -> bool: return String(c["scene"]) == only)
	var passes := int(OS.get_environment("REALM_MEM_PASSES")) if OS.get_environment("REALM_MEM_PASSES") != "" else 2
	for pass_i in passes:
		for cfg: Dictionary in cfgs:
			launcher.start_world_from_config(cfg.duplicate(true))
			await _frames(int(OS.get_environment("REALM_MEM_FRAMES")) if OS.get_environment("REALM_MEM_FRAMES") != "" else 10)
			var refs := {}
			if OS.get_environment("REALM_MEM_REFS") != "" and launcher.active_world != null:
				_collect(launcher.active_world, "valley", refs, 2)
			var live := _mb()
			var objs := Performance.get_monitor(Performance.OBJECT_COUNT)
			launcher.return_to_menu()
			await _frames(8)
			print("REALM_MEM pass %d %-8s live %.1f MB, at the menu %.1f MB (%+.1f over base); objects live %d, at the menu %d, resources %d" % [
				pass_i + 1, String(cfg["scene"]), live, _mb(), _mb() - base, objs,
				Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])
			for name: String in refs:
				var o: Object = (refs[name] as WeakRef).get_ref()
				if o != null and OS.get_environment("REALM_MEM_BREAK") == "":
					print("REALM_MEM still alive: %s (%s)" % [name, o.get_class() if o.get_script() == null else String((o.get_script() as Script).resource_path).get_file()])
			if OS.get_environment("REALM_MEM_BREAK") != "" and not refs.is_empty():
				# Experiment: are the survivors held by cycles among themselves? Null their object members.
				var before := _mb()
				var n := 0
				for name: String in refs:
					var o: Object = (refs[name] as WeakRef).get_ref()
					if o == null:
						continue
					for pr: Dictionary in o.get_property_list():
						if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and o.get(pr["name"]) is Object and int(pr["type"]) == TYPE_OBJECT:
							if n < 40:
								print("REALM_MEM cleared %s.%s -> %s" % [name, pr["name"], _label(o.get(pr["name"]))])
							o.set(pr["name"], null)
							n += 1
				await _frames(4)
				var alive := 0
				for name: String in refs:
					if (refs[name] as WeakRef).get_ref() != null:
						alive += 1
				print("REALM_MEM cycle break: %d members cleared, %d of %d still alive, %+.1f MB" % [n, alive, refs.size(), _mb() - before])
			if OS.get_environment("REALM_MEM_STATICS") != "":
				print("REALM_MEM statics ", _statics())
	if OS.get_environment("REALM_MEM_VALLEY") != "":
		for k in 2:
			launcher.start_world_from_config(cfgs[0].duplicate(true))
			await _frames(10)
			launcher.return_to_menu()
			await _frames(8)
			print("REALM_MEM extra valley %d: at the menu %.1f MB (%+.1f over base)" % [k + 1, _mb(), _mb() - base])
		# Which static caches hold it: each cleared in turn.
		var clears := {
			"LoadTrace": func() -> void: LoadTrace.spans.clear(); LoadTrace.idle.clear(),
			"CraftCellPatch._queue": func() -> void: load("res://world/grammar/craft_cell_patch.gd")._queue.clear(),
			"CritterRig._skin_cache": func() -> void: load("res://actors/critters/critter_rig.gd")._skin_cache.clear(),
			"AiVoxelModels._meshes": func() -> void: load("res://ai/models/ai_voxel_models.gd")._meshes.clear(),
			"CreatureLibrary._models": func() -> void: load("res://creatures/creature_library.gd")._models.clear(),
			"OrganicPropMaterials": func() -> void: load("res://world/foliage/organic_prop_materials.gd")._cache.clear(),
			"M4BiomeData._cache": func() -> void: load("res://world/structures/m4_biome_data.gd")._cache.clear(),
			"InnEvening._head_aabb_cache": func() -> void: load("res://scenes/inn/inn_evening.gd")._head_aabb_cache.clear(),
		}
		for name: String in clears:
			var before := _mb()
			(clears[name] as Callable).call()
			await _frames(4)
			print("REALM_MEM clear %-28s %+.1f MB" % [name, _mb() - before])
	launcher.queue_free()
	await _frames(4)
	print("REALM_MEM launcher freed: %.1f MB (%+.1f over base)" % [_mb(), _mb() - base])
	quit(0)
