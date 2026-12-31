extends SceneTree
## Cloud DB, the lead's order of 25 December ("a lord is beaten by reading him"): every lord at tiers 1 to 3 against a hero
## fit for that tier, by one who reads him (bots.json duels.styles.plain_reader) and by one who only swings (stranger),
## each in several halls. One JSON line a duel; docs/cloud/db/LORDS.md is made of them.
## godot --headless --path game --script res://world/dungeons/db/tools/run_db_lords.gd -- --out=<file> [--only=<id>,...] [--tiers=1,2,3] [--halls=3] [--swings=1: halls for the stranger] [--styles=plain_reader,stranger] [--part=0/3]

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const Halls := preload("res://world/dungeons/db/tests/test_db_lord_event.gd")      # --hall=1: the troll and the dragon in the halls made for them (--only=pillar_troll,roost_dragon --styles=hall_reader,plain_reader,stranger)
const Roosts := preload("res://world/dungeons/db/tests/test_db_lord_roost.gd")
const Sluices := preload("res://world/dungeons/db/tests/test_db_lord_sluice.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(n: String, or_else := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return or_else


func _run() -> void:
	var cfg := DelveBotRun.config().duplicate(true)
	cfg["fit_up"] = int(_arg("up", "0"))             # so many tiers better dressed than the place asks
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only := _arg("only").split(",", false)
	var part := _arg("part", "0/1").split("/")
	var f := FileAccess.open(_arg("out", "user://lords.jsonl"), FileAccess.WRITE)
	var i := -1
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if (not only.is_empty() and not only.has(String(def.id))) or String(def.get("host", "")) != "":
			continue
		i += 1
		if i % int(part[1]) != int(part[0]):
			continue
		for ts: String in _arg("tiers", "1,2,3").split(","):
			for hall in int(_arg("halls", "3")):
				Duels.shift = hall
				var p := Duels.plan_for(def, int(ts), knobs) if _arg("hall") != "1" else (Roosts.roost_place("roost", 5200 + 7919 * hall, int(ts)) if String(def.id) == "roost_dragon" else (Sluices.sluice_place("sluice", 6100 + 7919 * hall, int(ts)) if String(def.id) == "smuggler_queen" else Halls.troll_place("troll", 4131 + 7919 * hall, int(ts))))
				if p.is_empty():
					f.store_line(JSON.stringify({id = def.id, tier = int(ts), hall = hall, ended = "no_plan"}))
					continue
				for style: String in _arg("styles", "plain_reader,stranger").split(","):
					if style == "stranger" and hall >= int(_arg("swings", "1")):
						continue
					# (laid out anew for each: what one fight broke in the hall would lie there for the next)
					var prep := [Duels.open_level(p.duplicate(true), int(DbBossBook.boss_pack(p).get("level", 0)))]
					var r := Duels.duel(world, p, style, cfg, 7 + hall * 101, prep)
					var row := {id = def.id, body = DbBossBook.boss_pack(p).species, kind = p.kind, tier = int(ts), hall = hall, style = style}
					for k: String in ["won", "ended", "seconds", "hp", "hero", "used", "phase", "hits", "taken", "turned", "hall", "seen"]:
						row[k] = r.get(k)
					f.store_line(JSON.stringify(row))
					f.flush()
	Duels.shift = 0
	f.close()
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	quit(0)
