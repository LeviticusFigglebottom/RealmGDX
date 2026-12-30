extends SceneTree
## Measures what quests.director_strength does: work posted, open at a time and quiet days, by seed, strength and days.
##   godot --headless --path game --script res://tests/config_live/probe_director.gd -- days=90
func _initialize() -> void:
	var days := 90
	var seeds := [5, 1]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("days="): days = int(a.trim_prefix("days="))
		if a.begins_with("seeds="): seeds = Array(a.trim_prefix("seeds=").split(",")).map(func(x: String) -> int: return int(x))
	for sd: int in seeds:
		var s := ValleySession.new()
		var boot := s.boot({"seed": sd, "player_slots": [0], "jump_in_year": 2})
		if not bool(boot.get("ok", false)):
			print("no boot ", boot); continue
		for active in [false, true]:                 # he does nothing / he ends one open piece of work every third day
			for st: String in ["off", "gentle", "normal", "insistent"]:
				s.game_session.config_overrides = {"quests.director_strength": st}
				var bd := ValleyQuestBoard.new(s)
				var d: Object = bd.ensure_density()
				d.join_player(0, int(s.active_settlement_id), "")
				var open_days: Array = []
				var n14 := 0
				var spawned := 0
				var first_nudge := -1
				for i in days:
					var r: Dictionary = d.step_day()
					spawned += int(r["spawned_today"])
					if first_nudge < 0 and int(r["nudges_today"]) > 0: first_nudge = i
					var act: Array = d.beat_engine.get_quests_by_state("active")
					if active and i % 3 == 2 and not act.is_empty():
						d.resolve_quest_moot(String(act[0]["quest_id"]), "him", "ended")
						act = d.beat_engine.get_quests_by_state("active")
					open_days.append(act.size())
					if i == 13: n14 = d.beat_engine.get_all_quests().size()
				var quiet := open_days.count(0)
				print("seed %d %s %-9s: %d in 14 d, %d in %d d, nudges %d first day %d, empty %d d, most open %d, mean open %.2f" % [sd, "works" if active else "idle ", st, n14, d.beat_engine.get_all_quests().size(), days, int(d._total_nudges), first_nudge, quiet, open_days.max(), open_days.reduce(func(a, b): return a + b, 0) / float(days)])
	quit(0)
