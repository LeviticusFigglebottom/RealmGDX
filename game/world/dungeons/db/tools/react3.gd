extends "res://world/dungeons/db/tests/test_db_barrow_king.gd"
## Of the plain blows met with the guard, how many are parries: for one who raises it 0.35, 0.5 and 0.65 s after the sign, by how long
## the blow is shown; and the standing guard beside them. Ten readers each, the king's own fight.
var got := {}


func _by_the_door(m: float) -> Vector3:                # (_duel asks this once, when the king is there)
	var bl := (world.site_dungeons as DbBarrow).boss_live()
	bl.best.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		var rec: Dictionary = bl.best.find(String(ev.attacker_id))
		if bool(ev.get("guard_break", false)) or String(ev.result) not in ["parried", "blocked", "guard_break", "hit"]:
			return
		var k := ("%.1f s by him" if String(ev.attacker_id) == bl.boss_id else "%.1f s by his people") % snappedf(bl.best._cur_windup(rec), 0.1)
		if not got.has(k):
			got[k] = {}
		got[k][String(ev.result)] = int(got[k].get(String(ev.result), 0)) + 1)
	return super(m)


func _run() -> void:
	vs = DelveBotRun.boot("")
	world = BarrowWorld.new()
	root.add_child(world)
	world.setup(vs)
	world.take(_place(int(vs.valley_map.dungeon_zone().dungeon_seed)))
	for g: String in _arg("games").split(","):         # "0.35", "0.5", "0.65": raised so long after the sign; "up": always up
		got = {}
		var won := 0
		for n: int in [7, 1, 2, 3, 4, 5, 6, 8, 9, 10]:
			var cfg := DelveBotRun.config().duplicate(true)
			cfg.duels["seed"] = n
			if g == "up":
				cfg.duels.styles["guard"] = cfg.duels.styles["guard_up"]
			else:
				cfg.reading["act_s"] = float(g) - float(cfg.reading.see_s)
			var r := _duel("guard", cfg)
			won += int(bool(r.won))
			print("ROW reacts %s seed %d: %s %.0f s, health left %d%%, phase %d, by the guard %s, %s, kit %d" % [g, n, "WON" if r.won else "dead", float(r.secs), int(100.0 * float(r.hero)), int(r.phase), answered_by("guard", r.how), str(r.how), int(r.used)])
		print("TABLE reacts %s: won %d of 10; plain blows of all of them, by how long shown: %s" % [g, won, str(got)])
	quit(0)
