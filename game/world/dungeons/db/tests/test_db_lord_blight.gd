extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## The source of the blight and what he sets on the floor (LordBlight), as the numbers go: no picture.
##   LP1  before country number 5 he fights as he did; from then on he sets pods, and they wait out of reach till then
##   LP2  a pod swells, glows, bursts: whoever stands by it is hurt, whoever stands off is not
##   LP3  broken before its time it does nothing
##   LP4  it hurts him too, and he reels: that is the opening
##   LP5  in his last part two stand at once, and never more bodies than he has
##   LP6  the newcomer who draws him over his own pods wins more often than the one who does not
##   PP1  planted: his pods do him nothing, and LP4 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_blight.gd [-- --fights=N]

const Blight := preload("res://world/dungeons/db/lord_blight.gd")


func _run() -> void:
	var fights := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.get_slice("=", 1).to_int()
	var d := DbBossBook.def_of("blight_source")
	RegionSwitch.play(3)
	var knobs := DungeonRoster.resolve_knobs({})
	_plan = Duels.plan_for(d, 2, knobs)
	var before := (DbBossBook.card(_plan).def as Dictionary).has("event")
	RegionSwitch.play(5)
	var after := (DbBossBook.card(_plan).def as Dictionary).has("event")
	_cfg = DelveBotRun.config()
	_world = DelveBotWorld.new()
	root.add_child(_world)
	_world.setup(DelveBotRun.boot(""))
	RegionSwitch.play(5)                            # (the session has just set its own)
	_prep = Duels.open_level(_plan, int(DbBossBook.boss_pack(_plan).level))
	var bot := _stand()
	var bl := bot.boss_live()
	var ev: Blight = bl.event as Blight
	_ok(not before and after and ev != null and ev.pods.size() == 4 and ev.pods.all(func(p: Dictionary) -> bool: return float(ev._rec(p).cell.y) < -100.0), "LP1 from number 5 on he has four pods, and they wait under the floor")
	if ev == null:
		print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
		quit(1)
		return
	_wakes(bot)
	var first := func() -> Dictionary:
		for p: Dictionary in ev.pods:
			if p.state != "under":
				return p
		return {}
	var mid := _mid(bot)
	var off := func() -> Vector3:                                   # beyond what bursts
		var p: Dictionary = first.call()
		if p.is_empty():
			return mid
		var c := ev._rec(p).cell as Vector3
		var best_at := mid
		for k: Vector3i in bot._nodes:
			var q := Vector3(bot._nodes[k])
			if bl.event.in_hall(q) and q.distance_to(c) * S > 3.0 and (best_at.distance_to(c) * S <= 3.0 or q.distance_to(mid) < best_at.distance_to(mid)):
				best_at = q
		return best_at
	var seen := {}
	var watch := func() -> void:
		for p: Dictionary in ev.pods:
			seen[String(p.state)] = true
	var burst := func() -> bool: return seen.has("bursts")
	var calm := func() -> void:                                     # until none of the pods before is left
		_goes_by(bot, 20.0, off, func() -> bool: return ev.kneels < 0.0 and ev.pods.all(func(p: Dictionary) -> bool: return p.state == "under") and float(bl.boss_rec().reel_t) <= 0.0)
		bl.boss_rec().reel_t = 0.0
		seen.clear()
	calm.call()
	var far_had := _pod_hurt(bl)
	_goes_by(bot, 40.0, off, burst, watch)
	var far_took := _pod_hurt(bl) - far_had
	calm.call()
	far_had = _pod_hurt(bl)
	var by := func() -> Vector3:
		var p: Dictionary = first.call()
		return (ev._rec(p).cell as Vector3) + Vector3(12, 0, 0) if not p.is_empty() and p.state != "bursts" else mid
	_goes_by(bot, 40.0, by, burst, watch)
	_ok(seen.has("ripe") and far_took == 0 and _pod_hurt(bl) > far_had, "LP2 a pod swells, glows and bursts: off it nobody is hurt, by it he is (%d, %d)" % [far_took, _pod_hurt(bl) - far_had], str(seen.keys()))
	# broken
	calm.call()
	var had := _pod_hurt(bl)
	_goes_by(bot, 40.0, by, func() -> bool: return not (first.call() as Dictionary).is_empty(), watch)
	var q1: Dictionary = first.call()
	if not q1.is_empty():
		var r1 := ev._rec(q1)
		bl.best._damage_occupant(r1, 500.0, "cut", 0, Vector3.FORWARD, 0, "melee")
	_goes_by(bot, 3.0, by, Callable(), watch)
	_ok(not q1.is_empty() and not seen.has("ripe") and _pod_hurt(bl) == had and String(q1.state) == "under" and bool(ev._rec(q1).alive), "LP3 broken before its time it does nothing, and is there for another time")
	# his own: he is stood by it
	for planted: bool in [false, true]:
		Blight.planted_his_friend = planted
		calm.call()
		var him := bl.boss_rec()
		var ai: MonsterAI = him.ai
		ai.hp = ai.max_hp
		var reels := [0.0]
		seen.clear()
		_goes_by(bot, 40.0, off, func() -> bool: return seen.has("bursts"), func() -> void:
			watch.call()
			var p: Dictionary = first.call()
			if not p.is_empty() and ev.kneels < 0.0:
				him.cell = (ev._rec(p).cell as Vector3) + Vector3(14, 0, 0))
		reels[0] = float(him.reel_t) if String(him.reel_kind) == "staggered" else 0.0
		if planted:
			_ok(ai.hp > ai.max_hp - 0.5 and reels[0] <= 0.0, "PP1 planted: his pods do him nothing, and LP4 is red")
		else:
			_ok(ai.hp < ai.max_hp * 0.96 and reels[0] > 1.5, "LP4 his own pod costs him %.0f of %.0f and he reels %.1f s" % [ai.max_hp - ai.hp, ai.max_hp, reels[0]])
	Blight.planted_his_friend = false
	var ai2: MonsterAI = bl.boss_rec().ai
	ai2.hp = ai2.max_hp * 0.28
	bl._phases(bl.fight.on_hp(0.28), 0)
	var most := [0]
	_goes_by(bot, 30.0, off, Callable(), func() -> void: most[0] = maxi(most[0], ev.standing()))
	_ok(bl.fight.phase == 2 and most[0] == 2, "LP5 in his last part %d stand at once" % most[0])
	bot._teardown()
	var won := {"answers": 0, "misses": 0}
	for i in fights:
		Duels.shift = i
		var pl := Duels.plan_for(d, 2, knobs)
		if pl.is_empty():
			continue
		var prep: Array = [Duels.open_level(pl, int(DbBossBook.boss_pack(pl).level))]
		for how: String in won:
			var r := Duels.duel(_world, pl, how, _cfg, 7 + i * 101, prep)
			won[how] += int(bool(r.won))
			print("    fight %d %s: %s in %.0f s, hero %.2f, lord %.2f, taken %d, %s, parts %s" % [i, how, r.ended, r.seconds, float(r.get("hero", 0.0)), r.hp, int(r.get("taken", 0)), str((r.get("seen", {}) as Dictionary).get("results", {})),
				str((r.get("seen", {}) as Dictionary).get("phases", {}))])
	_ok(int(won.answers) > int(won.misses), "LP6 who draws him over his pods wins %d of %d, who does not %d" % [won.answers, fights, won.misses])
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)


## How often a pod has hurt the hero of this fight.
func _pod_hurt(bl: DbBossLive) -> int:
	return int(bl.event.get(&"hurt_n"))
