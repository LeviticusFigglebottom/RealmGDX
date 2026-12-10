extends SceneTree
## Linux CLI vs MinGW DLL (through the Godot binding): prints the per-decade hash lines of
## 6 presets x seed 1 x 50 years in the chronicle_cli --hash format, plus a save/load round-trip.
##   godot --headless --path spikes/chronicle_view -s res://hash_check.gd -- --out=<file>
func _init() -> void:
	var data := ProjectSettings.globalize_path("res://").path_join("../../data/config").simplify_path()
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	var lines: Array[String] = []
	# A fresh checkout has no .godot/extension_list.cfg until the project is imported once: then the
	# class is missing. Fail loudly (and write the failure) instead of erroring inside _init and hanging.
	if not ClassDB.class_exists("Chronicle"):
		_finish(out_path, "ERROR: class Chronicle not registered (run godot --headless --import first)", 2)
		return
	for f in DirAccess.get_files_at(data.path_join("presets")):
		if not f.ends_with(".json"):
			continue
		var ch: Object = ClassDB.instantiate("Chronicle")
		if ch == null:
			_finish(out_path, "ERROR: ClassDB.instantiate(Chronicle) returned null", 2)
			return
		ch.set_threads(6)
		if not ch.create(data.path_join("presets/" + f), 1, data.path_join("schema.json")):
			print("ERROR ", f, ": ", ch.get_error())
			continue
		lines.append("# " + f.get_basename())
		lines.append(_short(ch.hash_line()))
		for d in 5:
			ch.run_years(10)
			lines.append(_short(ch.hash_line()))
	# Save/load round-trip through the DLL: save at y30, load, run to y50, compare with straight run.
	var a: Object = ClassDB.instantiate("Chronicle")
	a.create(data.path_join("presets/old_empire.json"), 2, data.path_join("schema.json"))
	a.run_years(30)
	var sav := OS.get_user_data_dir().path_join("rt30.sav")
	a.save_snapshot(sav)
	a.run_years(20)
	var b: Object = ClassDB.instantiate("Chronicle")
	var ok: bool = b.load_snapshot(sav, data.path_join("schema.json"))
	b.run_years(20)
	lines.append("# roundtrip old_empire seed 2 save@y30 load -> y50: straight %s loaded %s %s" % [a.state_hash(), b.state_hash(),
		"MATCH" if ok and a.state_hash() == b.state_hash() else "MISMATCH " + b.get_error()])
	var rt_ok: bool = ok and a.state_hash() == b.state_hash()
	# Players through the DLL (SIM_CONTRACT §20): two slots join, slot 0 travels, slot 1 focuses; a save/load
	# in between must not change the hash, and the region scope is the union of the focus areas.
	var pl_ok := true
	var c: Object = ClassDB.instantiate("Chronicle")
	c.create(data.path_join("presets/old_empire.json"), 7, data.path_join("schema.json"))
	var towns: Array = c.get_settlements()
	var s1: int = towns[0]["id"]
	var s2: int = towns[1]["id"]
	c.player_join(0, s1, 0)
	c.player_join(1, s2, 0)
	c.run_years(1)
	var ps: Array = c.players()
	pl_ok = pl_ok and ps.size() == 2 and ps[0]["active"] and ps[1]["active"]
	var me: int = ps[0]["person"] if ps.size() > 0 else 0
	c.submit(me, 0, 0, PackedInt64Array([s2]), 1)          # travel
	c.submit(me, 1, 4, PackedInt64Array(), 1)              # forged: slot 1 does not own slot 0's person
	c.set_focus_province(1, int(towns[2]["province"]), 1)
	c.request_compression(0, 8, 2)
	c.run_years(1)
	ps = c.players()
	pl_ok = pl_ok and ps.size() == 2 and int(ps[0]["location"]) == s2 and int(ps[0]["last_client_seq"]) == 2
	var sav2 := OS.get_user_data_dir().path_join("players.sav")
	c.save_snapshot(sav2)
	c.run_years(2)
	var d: Object = ClassDB.instantiate("Chronicle")
	pl_ok = pl_ok and d.load_snapshot(sav2, data.path_join("schema.json"))
	d.run_years(2)
	pl_ok = pl_ok and c.state_hash() == d.state_hash() and d.players().size() == 2 and c.region_provinces().size() > 0
	lines.append("# players 2 slots, travel, forged actor, focus, save@y2 load -> y4: %s region %d compression %d %s" % [c.state_hash(),
		c.region_provinces().size(), c.compression_factor(), "MATCH" if pl_ok else "MISMATCH"])
	_finish(out_path, "\n".join(lines), 0 if (rt_ok and pl_ok) else 1)

func _finish(out_path: String, text: String, code: int) -> void:
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa:
			fa.store_string(text + "\n")
			fa.close()
	quit(code)

func _short(l: String) -> String:
	var p := l.split(" ", false)
	return " ".join(p.slice(0, 3))
