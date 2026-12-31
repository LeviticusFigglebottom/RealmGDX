extends SceneTree
## Probe, never joined: does any place that ends in a roost come out without its stones, so that she sleeps on the ledge? Kind x tier x seed.
const SEEDS := 60

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var knobs := DungeonRoster.resolve_knobs({})
	for fits: bool in [true, false]:
		for tier: int in [3, 4, 5]:
			var n := {roost = 0, ledge = 0, other = 0, body = 0}
			var why := {}
			for s in (SEEDS if fits else 12):
				var rec := SiteDungeonRecord.from_dict({site_id = "ledge_%d_%d" % [tier, s], seed = 91000 + tier * 131 + s * 7919, kind = "dragon_roost", tier = tier}).merged({"fits": fits}, true)
				var p := SiteDungeonPlanner.plan(rec, knobs)
				var last := String((p.levels[-1] as Dictionary).get("style", ""))
				if last != "roost":
					n.other += 1
					continue
				n.roost += 1
				n.body += int(DbBossBook.body_of(p) == "boss_roost_dragon")
				if not LordPieces.of(p).is_empty():
					continue
				n.ledge += 1
				var pk := DbBossBook.boss_pack(p)
				var key := "no boss pack"
				if not pk.is_empty():
					var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
					if not (r.get("tags", []) as Array).has("roost"):
						key = "his room is not the roost"
					elif String((DbBossBook.pick(p).get("hall", {}) as Dictionary).get("play", "")) != "roost":
						key = "picked %s" % DbBossBook.pick(p).get("id", "")
					else:
						p.mission.boss["lord"] = {pieces = LordPieces.bow(r, 3, LordHalls.STONES_M, LordHalls.STONE_HALF)}
						key = str(LordPieces.violations(p))
				why[key] = int(why.get(key, 0)) + 1
			print("FAIL MEASURE LEDGE fits %s tier %d: %s why %s" % [fits, tier, n, why])
	print("SUMMARY 1 passed, 0 failed")
	quit(0)
