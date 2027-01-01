extends SceneTree
## The picture's quality has one reader (GraphicsQuality.chosen) and three callers: the title menu, the settings, the valley.
##   QC1  a new profile plays at High in all three, and so does an older file that holds the old default distance (192)
##   QC2  whoever picks a quality in the settings has it after a restart, in all three: also Medium, also from the title menu
##   QC3  the draw distance alone changes nothing, chosen or not
##   QC4  a card with less than 6 GB, or none of its own memory, starts at Medium; one whose memory is not told at High
##   QC6  a file from before, whose choice was kept as a distance, keeps the choice and the distance
##   QC7  the settings show a row for the quality and none for the draw distance, which changes nothing that is drawn
##   QC8  every setting of the data has its row on a page, seen there, but for that distance (plant=unseen: none is seen)
##   QC5  "Restore defaults" goes back to nothing chosen
##   godot --headless --path game --script res://tests/ui/test_quality_chosen.gd

const Settings := preload("res://ui/settings_window.gd")
const Card := preload("res://polish/graphics_card.gd")
const DIR := "user://test_quality_chosen"

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


## The profile as the next start of the game reads it.
func _open() -> ClientPrefsStore:
	var p := ClientPrefsStore.new(true, "", DIR)
	p.load_slot(0)
	return p


## What the title menu, the settings and the valley say: three names.
func _three(p: ClientPrefsStore) -> Array[String]:
	var menu := MainMenu.new()
	menu.prefs_store = p
	menu._load_graphics_settings()
	var page := Settings.new()
	page.prefs = p
	GraphicsQuality.current_preset = GraphicsQuality.ULTRA      # what the last scene left behind is not what he chose
	var out: Array[String] = [String(menu.graphics_settings["quality"]), page._current_quality()]
	var lv := LivingValley.new()
	lv.prefs_store = p
	lv._apply_initial_graphics_quality()
	out.append(String(lv.graphics_quality_summary["preset_name"]))
	menu.free()
	page.free()
	lv.free()
	return out


func _run() -> void:
	var file := DIR.path_join("prefs_0.cfg")
	DirAccess.make_dir_recursive_absolute(DIR)
	DirAccess.remove_absolute(file)
	var p := _open()
	_ok("QC1", _three(p) == ["High", "High", "High"], "a new profile: %s" % [_three(p)])
	p.save_slot(0)
	var cf := ConfigFile.new()
	cf.load(file)
	cf.erase_section_key("prefs", "graphics.quality")
	cf.save(file)
	p = _open()
	_ok("QC1", int(cf.get_value("prefs", "display.render_distance")) == 192 and _three(p) == ["High", "High", "High"], "a file from before, distance 192: %s" % [_three(p)])

	for q: String in ["Medium", "Low", "Ultra", "High"]:
		var page := Settings.new()
		page.prefs = p
		page._on_quality_selected(Settings.QUALITY_PRESETS.find(q))
		page.free()
		p.save_slot(0)
		p = _open()
		_ok("QC2", _three(p) == [q, q, q] and int(p.get_pref(0, "display.render_distance")) == 192, "%s picked in the settings, after a restart: %s" % [q, _three(p)])
	var menu := MainMenu.new()
	menu.prefs_store = p
	menu.set_graphics_quality_preset("Medium")
	menu.free()
	p.save_slot(0)
	p = _open()
	_ok("QC2", _three(p) == ["Medium", "Medium", "Medium"], "Medium picked in the title menu: %s" % [_three(p)])

	p.reset_slot(0)
	_ok("QC5", _three(p) == ["High", "High", "High"], "the defaults restored: %s" % [_three(p)])
	p.set_pref(0, "graphics.quality", "ultra")
	p.set_pref(0, "display.render_distance", 128)
	p.save_slot(0)
	p = _open()
	_ok("QC3", _three(p) == ["Ultra", "Ultra", "Ultra"] and int(p.get_pref(0, "display.render_distance")) == 128, "Ultra, then the distance alone to 128: %s" % [_three(p)])
	p.set_pref(0, "graphics.quality", "auto")
	p.save_slot(0)
	p = _open()
	_ok("QC3", _three(p) == ["High", "High", "High"], "nothing chosen, the distance at 128: %s" % [_three(p)])
	var was := {}
	for d: int in [128, 192, 256, 384]:
		p.reset_slot(0)
		p.set_pref(0, "display.render_distance", d)
		p.save_slot(0)
		cf.load(file)
		cf.erase_section_key("prefs", "graphics.quality")
		cf.save(file)
		p = _open()
		was[d] = _three(p) if int(p.get_pref(0, "display.render_distance")) == d else ["the distance was changed"]
	_ok("QC6", was == {128: ["Low", "Low", "Low"], 192: ["High", "High", "High"], 256: ["High", "High", "High"], 384: ["Ultra", "Ultra", "Ultra"]}, "files from before: %s" % [was])

	p.reset_slot(0)
	var shown := Settings.new()
	root.add_child(shown)
	shown.setup(p, 0, {"persist": false})
	shown.open("display")
	await process_frame
	var rows := ["GraphicsRow_quality", "PrefRow_display_vsync", "PrefRow_display_render_distance", "PrefRow_graphics_quality"].map(func(n: String) -> bool: return shown.find_child(n, true, false) != null)
	_ok("QC7", rows == [true, true, false, false], "on the page: the quality, the vertical sync, the draw distance, the quality a second time: %s" % [rows])
	# every setting of the data is found by the player: open page after page and see which rows stand there
	var keys: Array = (JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("config/client_prefs.json")))["prefs"] as Array).map(func(d: Dictionary) -> String: return d["key"])
	var seen := {}
	for t: Dictionary in Settings.TABS:
		shown.select_tab(String(t["id"]))
		await process_frame
		for k: String in keys:
			var r := shown.find_child("GraphicsRow_quality" if k == "graphics.quality" else "PrefRow_" + k.replace(".", "_"), true, false) as Control
			if r != null and r.is_visible_in_tree() and not "plant=unseen" in OS.get_cmdline_user_args():
				seen[k] = String(t["id"])
	var unseen := keys.filter(func(k: String) -> bool: return not seen.has(k))
	_ok("QC8", unseen == ["display.render_distance"], "%d settings in the data, without a row on the pages: %s; graphics.quality on %s, audio.passing_voices on %s, gameplay.blow_marks on %s" % [
		keys.size(), unseen, seen.get("graphics.quality"), seen.get("audio.passing_voices"), seen.get("gameplay.blow_marks")])
	shown.queue_free()
	await process_frame

	var own := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	_ok("QC4", Card.small(own, 4096) and Card.small(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, 0) and not Card.small(own, 6128) and not Card.small(own, 16304) and not Card.small(own, 0),
		"4 GB and a card without its own memory are small; 6 GB, 16 GB and one that does not tell are not")
	var reg := "HKEY_LOCAL_MACHINE\\X\\0000\r\n    DriverDesc    REG_SZ    Small Card\r\n    HardwareInformation.qwMemorySize    REG_QWORD    0x80000000\r\n\r\nHKEY_LOCAL_MACHINE\\X\\0001\r\n    HardwareInformation.qwMemorySize    REG_QWORD    0x3fc000000\r\n    DriverDesc    REG_SZ    Big Card\r\n"
	_ok("QC4", Card.parse_video_mb(reg, "Big Card") == 16320 and Card.parse_video_mb(reg, "Small Card") == 2048 and Card.parse_video_mb(reg, "Other") == 0, "the memory is read of the card in use")
	GraphicsQuality.current_preset = GraphicsQuality.HIGH
	print("QUALITY CHOSEN: %d failed" % fails)
	quit(mini(fails, 1))
