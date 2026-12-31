extends "res://world/dungeons/db/tests/test_db_barrow_king.gd"
## BK5's own fight, for each pause between one of his people and the next, by ten readers of the same skill.

func _run() -> void:
	vs = DelveBotRun.boot("")
	world = BarrowWorld.new()
	root.add_child(world)
	world.setup(vs)
	world.take(_place(int(vs.valley_map.dungeon_zone().dungeon_seed)))
	for g: String in _arg("games").split(","):                  # "99n6": all at once, as before; "1n3": one, the next after 3 s
		DbBarrow.rules()["adds_out"] = int(g.get_slice("n", 0))
		DbBarrow.rules()["next_add_s"] = float(g.get_slice("n", 1))
		for style: String in ["guard"]:
			var won := 0
			var own := 0
			var sum := {}
			for n: int in [7, 1, 2, 3, 4, 5, 6, 8, 9, 10]:
				var cfg := DelveBotRun.config().duplicate(true)
				cfg.duels["seed"] = n
				cfg.duels.styles["guard"] = {"guard_up": true}
				var r := _duel(style, cfg)
				won += int(bool(r.won))
				own += int(answered_by(style, r.how))
				for k: String in r.how:
					sum[k] = int(sum.get(k, 0)) + int(r.how[k])
				print("ROW game %s style %s seed %d: %s %.0f s phase %d answered %s %s cues %s" % [g, style, n, "WON" if r.won else "dead", float(r.secs), int(r.phase), answered_by(style, r.how), str(r.how), str((r.cues as Array).slice(0, 12))])
			print("TABLE game %s style %s: won %d, by its own answer %d of 10, all blows %s" % [g, style, won, own, str(sum)])
	quit(0)
