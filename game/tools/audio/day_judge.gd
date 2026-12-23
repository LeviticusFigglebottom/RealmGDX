extends SceneTree
## Measures and judges again what heard_session.gd scen=round3 wrote (its files hold all that sounded, five times a second), after
## a change of data/audio/day_rule.json or of day_rule.gd.
##   godot --headless --path game --script res://tools/audio/day_judge.gd -- DIR [DIR ..]

const DayRule := preload("res://tools/audio/day_rule.gd")


func _initialize() -> void:
	var rule := DayRule.new(DataRoot.load_json(DayRule.DATA) as Dictionary)
	for dir: String in OS.get_cmdline_user_args():
		for name: String in DirAccess.get_files_at(dir):
			if not name.begins_with("heard_round3_") or not name.get_basename().right(3).trim_prefix("_").is_valid_int() or name.get_extension() != "json":
				continue
			var path := dir.path_join(name)
			var d := JSON.parse_string(FileAccess.get_file_as_string(path)) as Dictionary
			d["measured"] = rule.measure(d["trace"])
			d["outside"] = rule.judge(d["measured"], String(d["rule"]), float(d["hour"]))
			var f := FileAccess.open(path, FileAccess.WRITE)
			f.store_string(JSON.stringify(d))
			f.close()
			var m: Dictionary = d["measured"]
			print("%s %s: gap %.1f still %.2f bare %.2f once %d front %d %s" % [dir.get_file(), name.trim_prefix("heard_round3_").get_basename(), m["gap_s"], m["still"], m["bare"], m["at_once"], m["front"], d["outside"]])
	quit()
