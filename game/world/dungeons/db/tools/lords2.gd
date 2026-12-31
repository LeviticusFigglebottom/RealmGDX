extends "res://world/dungeons/db/tests/test_db_boss_duels.gd"
## Every lord who calls people, by one answer, in several halls, under several settings of the rules for many foes at once.
## godot --headless --path game --script res://world/dungeons/db/tools/lords2.gd -- --only=barrow_king,... --games=old,new,out1,out2 --style=dodge --halls=5

const RULES := {old = [0.0, 9], new = [0.6, 9], out1 = [0.6, 1], out2 = [0.6, 2]}      # blows_apart_s, adds_out


func _run() -> void:
	var cfg := DelveBotRun.config()
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only := _arg("only").split(",", false)
	var R: Dictionary = DbBossBook.rules()
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if String(def.get("host", "")) != "" or not (only.is_empty() or only.has(String(def.id))):
			continue
		if not (def.phases as Array).any(func(p: Dictionary) -> bool: return (p.get("room", []) as Array).has("adds")):
			continue
		var won := {}
		for h in int(_arg("halls")) if _arg("halls") != "" else 5:
			shift = h
			var p := plan_for(def, int((cfg.duels.get("tiers", {}) as Dictionary).get(String(def.id), cfg.duels.get("tier", 2))), knobs)
			if p.is_empty():
				continue
			var prep: Array = [open_level(p, int(DbBossBook.boss_pack(p).get("level", 0)))]
			for g: String in _arg("games").split(","):
				R["blows_apart_s"] = RULES[g][0]
				R["adds_out"] = RULES[g][1]
				for style: String in _arg("style").split(","):
					var r := duel(world, p, style, cfg, 7 + h * 101, prep)
					var k := "%s/%s" % [g, style]
					won[k] = int(won.get(k, 0)) + int(bool(r.won))
					print("DUEL %s %s hall %d escort %s: %s %.0f s boss %d%% hero %d%% kit %d taken %d" % [String(def.id), k, h, str(DbBossBook.boss_pack(p).get("escort", [])), String(r.ended), float(r.seconds), int(100 * float(r.hp)), int(100 * float(r.get("hero", 0.0))), int(r.get("used", 0)), int(r.get("taken", 0))])
		print("TABLE %s %s" % [String(def.id), str(won)])
	quit(0)
