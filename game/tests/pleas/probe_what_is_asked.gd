extends SceneTree
## Cloud MQ, the generated quests (docs/cloud/mq/GENERATED.md): what the notice board asks over a player's first thirty days,
## day by day, over seeds and presets, with nobody answering. A measure, not a gate.
##   godot --headless --path game --script res://tests/pleas/probe_what_is_asked.gd [-- days=30 seeds=1,7,11,13,21 presets=old_empire,... base]

const TPD := 1440


func _initialize() -> void:
	var days := 30
	var seeds: Array = [1, 7, 11, 13, 21]
	var presets: Array = ["old_empire", "shattered_provinces", "frontier_colonies"]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("days="):
			days = int(a.trim_prefix("days="))
		elif a.begins_with("seeds="):
			seeds = Array(a.trim_prefix("seeds=").split(","))
		elif a.begins_with("presets="):
			presets = Array(a.trim_prefix("presets=").split(","))
		elif a == "base":                      # the board as it was before the pleas
			PleaBook.planted_nobody = true
	for preset: String in presets:
		for sd: Variant in seeds:
			_world(preset, int(sd), days)
	quit()


func _world(preset: String, sd: int, days: int) -> void:
	var s := ValleySession.new()
	var b := s.boot({"seed": sd, "preset": preset, "player_slots": [0], "opening_start": true})
	if not bool(b.get("ok", false)):
		print("W %s %d BOOT %s" % [preset, sd, str(b)])
		return
	var ch: Object = s.chronicle
	var home := int(s.active_settlement_id)
	var t0 := int(ch.call(&"get_tick"))
	var seen := {}                # quest id -> {src, kind, here, title, words, from, to}
	var first: Array = []
	var here_days := 0
	var open_days := 0
	for d in range(0, days + 1):
		if d > 0:
			ch.call(&"run_to_tick", t0 + d * TPD)
		s.sync_all()
		var rows: Array = s.quest_board.notices(0)
		if d == 0:
			for n: Dictionary in rows:
				first.append("%s%s" % [_kind(s, n), "" if bool(n["local"]) else "(away)"])
		var here := 0
		for n: Dictionary in rows:
			var id := String(n["quest_id"])
			here += int(bool(n["local"]))
			if not seen.has(id):
				seen[id] = {"src": String(n["source"]), "kind": _kind(s, n), "here": bool(n["local"]), "title": String(n["title"]), "obj": String(n["objective"]), "from": d, "to": d, "top": false}
			seen[id]["to"] = d
		for n: Dictionary in rows.slice(0, 5):
			seen[String(n["quest_id"])]["top"] = true
		here_days += int(here > 0)
		open_days += rows.size()
	var count := {}
	for id: String in seen:
		var q: Dictionary = seen[id]
		var k := "%s|%s|%s" % [q["src"], q["kind"], "here" if bool(q["here"]) else "away"]
		if not count.has(k):
			count[k] = [0, 0, 0]
		count[k][0] += 1
		count[k][1] += int(q["to"]) - int(q["from"]) + 1
		count[k][2] += int(bool(q["top"]))
	print("W %s %d | home %s | first evening %s | days with one here %d/%d | mean on board %.1f" % [preset, sd, s.settlement_name(home), first, here_days, days + 1, float(open_days) / float(days + 1)])
	var ks := count.keys()
	ks.sort()
	for k: String in ks:
		print("N %s|%d|%s|%d|%d|%d" % [preset, sd, k, count[k][0], count[k][1], count[k][2]])
	for id: String in seen:
		if bool(seen[id]["here"]):
			print("  Q %s %s d%d-%d '%s' -- %s" % [seen[id]["src"], seen[id]["kind"], seen[id]["from"], seen[id]["to"], seen[id]["title"], seen[id]["obj"]])
	s.release()


func _kind(s: ValleySession, n: Dictionary) -> String:
	var id := String(n["quest_id"])
	var q: Dictionary = s.quest_director.get_quest(id)
	if q.is_empty() and s.quest_board.density != null:
		q = s.quest_board.density.beat_engine.get_quest(id)
	return String(q.get("situation_kind", String(n["source"])))
