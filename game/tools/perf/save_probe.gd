extends SceneTree
## P1 perf: a valley save by its parts:   godot --headless --path game --script res://tools/perf/save_probe.gd
func _initialize() -> void:
	_run.call_deferred()


func _t(what: String, f: Callable) -> Variant:
	var t0 := Time.get_ticks_usec()
	var r: Variant = f.call()
	print("SAVE %-28s %8.1f ms" % [what, (Time.get_ticks_usec() - t0) / 1000.0])
	return r


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var lv: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	lv.valley_seed = 1
	lv.autosave_root = "user://save_probe/saves"
	lv.prefs_dir = "user://save_probe/prefs"
	lv.quick_save_base = "user://save_probe/quick/quick.rlmsav"
	root.add_child(lv)
	for _i in 10:
		await process_frame
	var gs: GameSession = lv.session.game_session
	var p := OS.get_user_data_dir().path_join("save_probe/one.rlmsav")
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	for k in 2:
		var plan: Array = _t("the plan (every to_dict)", func() -> Variant: return gs._collect_game_plan())
		var copy: Array = _t("a deep copy of it", func() -> Variant: return plan.duplicate(true))
		_t("encode the plan", func() -> Variant: return GameSession.encode_game_plan(copy))
		if k == 0:
			for s: int in gs.active_slot_ids():
				_t("  notice feed, slot %d" % s, func() -> Variant: return gs.notice_feed.to_dict(s) if gs.notice_feed.has_slot(s) else null)
			for sub_name: String in gs._subsystem_order:
				var sub: Object = gs._subsystems[sub_name]
				if sub == null or not sub.has_method(&"save_chunk_tag") or not sub.has_method(&"to_dict"):
					continue
				var tag := String(sub.call(&"save_chunk_tag"))
				var spec := SaveGame.spec_of(tag)
				var per_slot: bool = tag == "PLYR" or (String(spec.get("scope", "world")) in ["slot", "mixed"] and (spec.get("sections", []) as Array).is_empty())
				var ts := Time.get_ticks_usec()
				if per_slot:
					for s2: int in gs.active_slot_ids():
						sub.call(&"to_dict", s2)
					if sub.has_method(&"save_shared_dict"):
						sub.call(&"save_shared_dict")
				else:
					sub.call(&"to_dict")
				if Time.get_ticks_usec() - ts > 3000:
					print("SAVE     to_dict of %-20s %6.1f ms  %s %s" % [sub_name, (Time.get_ticks_usec() - ts) / 1000.0, tag, (sub.get_script() as Script).resource_path])
		if k == 0:
			for pair: Array in [[lv.road_encounters, ["caravan_sim", "rumour_sim", "wildlife_sim", "mercenary_sim", "festival_sim"]],
					[lv.wilderness_sites, ["herbalism_sim", "astronomy_sim", "wildlife_sim", "mining_sim"]],
					[lv.activity_stations, ["combat_sim", "campcraft_sim", "stealth_sim", "horsemanship_sim", "retinue_sim", "wildlife_sim"]]]:
				_t("%s, whole" % (pair[0].get_script() as Script).get_global_name(), func() -> Variant: return pair[0].export_state_dict())
				for m: String in pair[1]:
					var sim: Object = pair[0].get(m)
					var ex: Dictionary = _t("    " + m, func() -> Variant: return sim.call(&"export_state_dict"))
					print("SAVE      %d letters" % str(ex).length())
		_t("collect game chunks", func() -> Variant: return gs._collect_game_chunks())
		_t("Chronicle.save_snapshot", func() -> Variant: return gs.chronicle.call(&"save_snapshot", p + ".c"))
		_t("whole save_to_file", func() -> Variant: return gs.save_to_file(p))
	for k3 in 2:
		var open: Array = gs._collect_game_plan()
		var own: Dictionary = _t("take_for_save, to write behind", func() -> Variant: return gs.take_for_save(p + ".c", {}, true))
		var differ: Array = []
		var x := GameSession.encode_game_plan(open)
		var y := GameSession.encode_game_plan(own["plan"])
		for i in x.size():
			if x[i]["payload"] != y[i]["payload"] or String(x[i].get("error", "")) != String(y[i].get("error", "")):
				differ.append(String(x[i]["tag"]) + " " + String(y[i].get("error", "")))
		print("SAVE same %d parts held or not: %s" % [x.size(), "yes" if differ.is_empty() else str(differ)])
	var b := FileAccess.get_file_as_bytes(p)
	print("SAVE %.2f MB" % (b.size() / 1048576.0))
	_t("read_envelope", func() -> Variant: return SaveGame.read_envelope(b))
	var c1: int = _t("crc32, script", func() -> Variant: return SaveGame.crc32(b))
	var c2: int = _t("crc32, gzip trailer", func() -> Variant:
		var z := b.compress(FileAccess.COMPRESSION_GZIP)
		return z.decode_u32(z.size() - 8))
	print("SAVE same crc: %s" % (c1 == c2))
	quit()
