extends SceneTree
## In how many worlds is some realm truly at odds with the home realm (at war, or a claim one way or the other)? Not a test: it prints.
##   godot --headless --path game --script res://tests/stories/probe_odds.gd [-- presets=... seeds=...]


func _initialize() -> void:
	var o := {"presets": "dark_age,old_empire,shattered_provinces,age_of_sail,golden_age,frontier", "seeds": "1,5,11,13", "jump": "5"}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	for pr: String in String(o.presets).split(","):
		for sd: String in String(o.seeds).split(","):
			var s := ValleySession.new()
			if not bool(s.boot({"seed": int(sd), "preset": pr, "player_slots": [0], "jump_in_year": int(o.jump)}).get("ok", false)):
				print("ODDS %s %s does not boot" % [pr, sd])
				break
			var snap := ValleyStories.snapshot(s)
			var ours := int(snap["realm"])
			var row := StoryCast.realm_row(snap, ours)
			var on_us := (snap["realms"] as Array).filter(func(r: Dictionary) -> bool: return ours in Array(r.get("claims", []))).size()
			print("ODDS %s %s: realm %s, at war with %s, claims %s, claimed by %d, threat %s, realms %d, rule %s, the Crown %s, the War %s" % [pr, sd, row.get("name", "none"), row.get("at_war_with", []), row.get("claims", []), on_us, row.get("threat", "?"), (snap["realms"] as Array).size(),
				row.get("government", "?"), "may come" if StoryEngine.requires_met(snap, StoryEngine.line("crown")) else "may not", "may come" if StoryEngine.requires_met(snap, StoryEngine.line("war")) else "may not"])
			s.release()
	quit()
