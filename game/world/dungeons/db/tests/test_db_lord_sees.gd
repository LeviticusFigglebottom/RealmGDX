extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## The one who sees where a man will be (LordSees), as the numbers go: no picture.
##   LN1  before country number 5 she fights as she did; from then on she looks
##   LN2  the eye opens ahead of who walks on, by as much as he goes in that time, and under the feet of who stands
##   LN3  who walks on is met by it, who stops is not; she has seen wrongly, it costs her health and she reels
##   LN4  bent over the water she is under her coils: a blow there does a third
##   LN5  in her last part she looks three times
##   LN6  the newcomer who changes his step wins more often than the one who runs straight on
##   NP1  planted: the eye opens where he is, not where he goes, and LN2 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_sees.gd [-- --fights=N]

const Sees := preload("res://world/dungeons/db/lord_sees.gd")


func _run() -> void:
	var fights := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.get_slice("=", 1).to_int()
	var d := DbBossBook.def_of("naga_oracle")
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
	var ev: Sees = bl.event as Sees
	_ok(not before and after and ev != null, "LN1 from number 5 on she looks, before she does not", String(_plan.get("kind", "")))
	if ev == null:
		quit(1)
		return
	_wakes(bot)
	var mid := _mid(bot)
	var him := bl.boss_rec()
	var ai: MonsterAI = him.ai
	# he goes up and down before her at a walk of 3 m/s, twelve paces long, or stands
	var ahead := {"walks": 0.0, "stands": 0.0, "planted": 0.0}
	for how: String in ahead:
		Sees.planted_here = how == "planted"
		ev._shown_own = 0
		ai.hp = ai.max_hp
		var gone := [0.0]
		var at := func() -> Vector3:
			if how == "stands":
				return mid
			gone[0] = bl.best.sim_time * 3.0
			return mid + Vector3(pingpong(gone[0], 5.0) - 2.5, 0, 0) / S
		var got := [-1.0]
		_goes_by(bot, 60.0, at, func() -> bool: return got[0] >= 0.0, func() -> void:
			if not ev.spots.is_empty() and got[0] < 0.0:
				got[0] = DbBossLive._flat((ev.spots[0] as Dictionary).at, bot.hero.global_position))
		ahead[how] = got[0]
		_goes_by(bot, 5.0, func() -> Vector3: return mid, func() -> bool: return ev.doing == "" and ev.spots.is_empty())
	Sees.planted_here = false
	_ok(float(ahead.walks) > 1.6 and float(ahead.stands) >= 0.0 and float(ahead.stands) < 0.4, "LN2 the eye opens %.1f m ahead of who walks, %.1f m from who stands" % [ahead.walks, ahead.stands])
	_ok(float(ahead.planted) >= 0.0 and float(ahead.planted) < 0.4, "NP1 planted: it opens where he is (%.1f m), and LN2 is red" % ahead.planted)
	var got3 := {}
	for how: String in ["walks on", "stops"]:
		ev._shown_own = 0
		ai.hp = ai.max_hp
		_goes_by(bot, 4.0, func() -> Vector3: return mid)
		ev._next = 0.01
		var met0: int = ev.met_n
		var wrong0: int = ev.wrong_n
		var from := [0.0]
		var stood := [Vector3.INF]
		var at := func() -> Vector3:                 # he sets out as she opens her eyes: up to her side of the hall at 2.5 m/s
			if ev.doing == "bends" or ev.doing == "":
				from[0] = bl.best.sim_time
				return mid
			if how == "stops" and not ev.spots.is_empty():
				if not (stood[0] as Vector3).is_finite():
					stood[0] = bl.best.world_to_cell(bot.hero.global_position)
				return stood[0]
			return mid + Vector3(1, 0, 0) * minf((bl.best.sim_time - from[0]) * 2.5, 6.0) / S
		_goes_by(bot, 30.0, at, func() -> bool: return ev._shown_own > 0)
		got3[how] = [ev.met_n - met0, ev.wrong_n - wrong0, ai.max_hp - ai.hp, float(him.reel_t) if String(him.reel_kind) == "staggered" else 0.0]
	_ok(got3["walks on"][0] == 1 and got3["walks on"][1] == 0 and got3["stops"][0] == 0 and got3["stops"][1] == 1 and float(got3["stops"][2]) > 1.0 and float(got3["stops"][3]) > 1.5,
		"LN3 who walks on is met by it, who stops is not, and she reels", str(got3))
	ev._lets_be(him, bl.best.sim_time)
	var open_k: float = ev.guard_k()
	ev._bends(him, bl.best.sim_time)
	_ok(open_k == 1.0 and ev.guard_k() < 0.4, "LN4 bent down a blow does %.2f of itself" % ev.guard_k())
	ev._lets_be(him, bl.best.sim_time)
	bl._phases(bl.fight.on_hp(0.5), 0)
	bl._phases(bl.fight.on_hp(0.28), 0)
	ev._shown_own = 0
	var most := [0]
	_goes_by(bot, 60.0, func() -> Vector3: return mid, func() -> bool: return ev._shown_own > 0, func() -> void: most[0] = maxi(most[0], ev._looked))
	_ok(bl.fight.phase == 2 and most[0] == 3, "LN5 in her last part she looks %d times" % most[0])
	bot._teardown()
	var won := {"answers": 0, "learner": 0, "misses": 0}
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
			print("    by %d %s: %s, strokes %s" % [i, how, str(r.get("own", {})), str((r.get("seen", {}) as Dictionary).get("by", {}))])
	_ok(int(won.answers) > int(won.misses), "LN6 who changes his step wins %d of %d, who does not %d; who learns it there %d" % [won.answers, fights, won.misses, won.learner])
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
