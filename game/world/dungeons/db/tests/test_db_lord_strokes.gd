extends SceneTree
## The stroke each lord has to himself, and its answer, met by a newcomer (bots.json duels.styles: "answers" has read the place, "misses" is the
## same hand that has not).
##   LS1  nobody shares one: a counted stroke belongs to one lord; no lord in OWN ends by a heavy that turns into a sweep
##   LS2  the founder's maul falls with the last toll and not before, in the dark and held back alike: five tolls, and four in his last part
##   LS3  his own stroke hurts the newcomer who counts less than half as often as the one who does not
##   LS4  and he wins more often
##   LP1  planted: a bell that tolls by its own clock, and LS2 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_strokes.gd [-- --fights=N]

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const OWN := {"house_founder": ["toll", "toll_short"]}

var _good := 0
var _bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


## The tolls heard up to each landing, off the numbers the fight gives: [[heard, of, the last one's distance from the landing in seconds], ...]
static func counted(fight: DbBossFight, late: float, stray := 0.0) -> Array:
	var out: Array = []
	for n in range(1, 13):
		var w := fight.windup(n, 0.6, n % 2 == 0)
		if int(w.tolls) <= 0:
			continue
		var hold := float(w.s) + late
		var heard := 0
		var last := INF
		while hold > 0.0:
			if heard < int(w.tolls) and DbBossFight.tolls_now(heard, int(w.tolls), float(w.toll_s), hold - stray * heard):
				heard += 1
				last = hold
			hold -= 1.0 / 60.0
		out.append([heard, int(w.tolls), last])
	return out


static func true_count(rows: Array) -> bool:
	return not rows.is_empty() and rows.all(func(r: Array) -> bool: return int(r[0]) == int(r[1]) and float(r[2]) <= 0.05)


func _run() -> void:
	var owner := {}
	var wrong: Array = []
	for b: Dictionary in DbBossBook.data().get("bosses", []):
		var mine: Dictionary = b.get("strokes", {})
		for s: String in mine:
			if int((mine[s] as Dictionary).get("tolls", 0)) > 0:
				if owner.has(s):
					wrong.append("%s shared" % s)
				owner[s] = b.id
		for s2: String in OWN.get(b.id, []):
			if not mine.has(s2):
				wrong.append("%s has no %s" % [b.id, s2])
		if OWN.has(b.id) and (b.phases as Array).any(func(p: Dictionary) -> bool: return p.has("feint")):
			wrong.append("%s still feints" % b.id)
	_ok(wrong.is_empty(), "LS1 each has his own stroke and nobody shares it", str(wrong))
	var d: Dictionary = (DbBossBook.data().bosses as Array).filter(func(b: Dictionary) -> bool: return b.id == "house_founder")[0]
	var fine := true
	var kinds := {}
	for ph in 3:
		for dark: bool in [false, true]:
			for late: float in [0.0, 0.4]:
				var f := DbBossFight.new(d, DbBossBook.rules(), [])
				f.phase = ph
				f.dark = dark
				var rows := counted(f, late)
				fine = fine and true_count(rows)
				for r: Array in rows:
					kinds[[ph, int(r[1])]] = true
	_ok(fine and kinds.has([0, 5]) and kinds.has([2, 4]) and not kinds.has([2, 5]), "LS2 he strikes with the last toll: five, and four in his last part", str(kinds.keys()))
	_ok(not true_count(counted(DbBossFight.new(d, DbBossBook.rules(), []), 0.0, 0.1)), "LP1 planted: a bell with a clock of its own, and LS2 is red")
	var cfg := DelveBotRun.config()
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var fights := 8
	var tier := int(((cfg.duels as Dictionary).get("tiers", {}) as Dictionary).get(String(d.id), (cfg.duels as Dictionary).get("tier", 2)))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.get_slice("=", 1).to_int()
		if a.begins_with("--tier="):
			tier = a.get_slice("=", 1).to_int()
	var won := {"answers": 0, "misses": 0}
	var met := {"answers": [0, 0], "misses": [0, 0]}        # his own stroke: [how often it hurt him, how often it fell]
	for i in fights:
		Duels.shift = i
		var p := Duels.plan_for(d, tier, knobs)
		if p.is_empty():
			continue
		var prep: Array = [Duels.open_level(p, int(DbBossBook.boss_pack(p).get("level", 0)))]
		for how: String in won:
			var r := Duels.duel(world, p, how, cfg, 7 + i * 101, prep)
			won[how] += int(bool(r.won))
			var seen: Dictionary = r.get("seen", {})
			for k in (seen.get("tells", []) as Array).size():
				if String(seen.tells[k][0]) == "heavy":
					met[how][1] += 1
					met[how][0] += int(String(seen.opens[k][0]) in ["hit", "guard_break"])
			print("    fight %d %s: %s in %.0f s, hero %.2f, lord %.2f, taken %d, %s" % [i, how, r.ended, r.seconds, float(r.get("hero", 0.0)), r.hp, int(r.get("taken", 0)), str((r.get("seen", {}) as Dictionary).get("results", {}))])
	_ok(int(met.answers[0]) * int(met.misses[1]) * 2 < int(met.misses[0]) * int(met.answers[1]), "LS3 his own stroke hurts the one who counts %d times of %d, the one who does not %d of %d" % [met.answers[0], met.answers[1], met.misses[0], met.misses[1]])
	_ok(int(won.answers) > int(won.misses) and int(won.answers) * 2 > fights, "LS4 the newcomer who counts wins %d of %d, the one who does not %d" % [won.answers, fights, won.misses])
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
