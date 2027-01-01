extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## The one who writes on the air (LordWrites), as the numbers go: no picture.
##   LW1  before country number 5 it fights as it did; from then on it writes
##   LW2  it goes off some paces first, and whoever stands where he stood is met by the line; two steps aside he is not
##   LW3  walked through before it is closed the line falls on the writer: it costs it health, it reels, and nobody else is hurt; so does a blow
##   LW4  in its last part it writes three, and one blot spoils them all
##   LW5  the newcomer who blots wins more often than the one who does not
##   WP1  planted: nothing spoils a line, and LW3 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_writes.gd [-- --fights=N]

const Writes := preload("res://world/dungeons/db/lord_writes.gd")


func _run() -> void:
	var fights := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.get_slice("=", 1).to_int()
	var d := DbBossBook.def_of("bone_lich")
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
	var ev: Writes = bl.event as Writes
	_ok(not before and after and ev != null, "LW1 from number 5 on it writes, before it does not", String(_plan.get("kind", "")))
	if ev == null:
		quit(1)
		return
	_wakes(bot)
	var mid := _mid(bot)
	ev._shown_own = 0
	var him := bl.boss_rec()
	var ai: MonsterAI = him.ai
	# where he stands when it writes, and how far off
	var far := [0.0]
	var stood := func() -> void:
		if ev.doing in ["write", "stands"]:
			far[0] = maxf(far[0], bl.best.cell_to_world(him.cell as Vector3).distance_to(bot.hero.global_position))
	var ran := func() -> bool: return ev.doing == "" and ev._shown_own > 0 and ev.lines.is_empty()
	_goes_by(bot, 60.0, func() -> Vector3: return mid, ran, stood)
	var still_hurt: int = ev.hurt_n
	ev._shown_own = 0
	var side := [Vector3.ZERO]
	var aside := func() -> Vector3:                 # two steps as it runs, and back afterwards
		for l: Dictionary in ev.lines:
			if l.state == "runs":
				side[0] = (l.dir as Vector3).cross(Vector3.UP) * 2.0 / S
		return mid + (side[0] as Vector3)
	_goes_by(bot, 60.0, aside, ran)
	_ok(far[0] >= 4.5 and still_hurt == 1 and ev.hurt_n == 1, "LW2 it writes %.1f m off; who stands still is met (%d), who steps aside is not (%d)" % [far[0], still_hurt, ev.hurt_n - still_hurt],
		"engaged %s, doing %s, hero %s, it %s, sees %s" % [bl.engaged, ev.doing, mid, him.cell, not bl._nearest_row(him).is_empty()])
	for how: String in ["walked through", "a blow", "planted"]:
		Writes.planted_no_blot = how == "planted"
		ev._shown_own = 0
		ai.hp = ai.max_hp
		var hurt0: int = ev.hurt_n
		var n0: int = ev.blotted_n
		var at := func() -> Vector3:
			if ev.doing == "stands" and how != "a blow":
				return bl.best.world_to_cell(ev.lines[0].at as Vector3) if not ev.lines.is_empty() else mid
			return mid
		_goes_by(bot, 60.0, at, func() -> bool: return ev.blotted_n > n0 or ev._shown_own > 0, func() -> void:
			if how == "a blow" and ev.doing == "stands":
				bl.best._damage_occupant(him, 1.0, "cut", 0, Vector3.FORWARD, 0, "melee"))
		var reels := float(him.reel_t) if String(him.reel_kind) == "staggered" else 0.0
		if how == "planted":
			_ok(ev.blotted_n == n0 and ai.hp > ai.max_hp - 0.5, "WP1 planted: nothing spoils a line, and LW3 is red")
		else:
			_ok(ev.blotted_n == n0 + 1 and ai.hp < ai.max_hp * 0.96 and reels > 1.5 and ev.hurt_n == hurt0 and ev.lines.is_empty(),
				"LW3 %s: it costs the writer %.0f of %.0f, it reels %.1f s, and nobody else is hurt" % [how, ai.max_hp - ai.hp, ai.max_hp, reels])
		_goes_by(bot, 4.0, func() -> Vector3: return mid)
	Writes.planted_no_blot = false
	ai.hp = ai.max_hp * 0.28
	bl._phases(bl.fight.on_hp(0.5), 0)
	bl._phases(bl.fight.on_hp(0.28), 0)
	var most := [0]
	var last: int = ev.blotted_n
	_goes_by(bot, 60.0, func() -> Vector3: return bl.best.world_to_cell(ev.lines[2].at as Vector3) if ev.doing == "stands" and ev.lines.size() == 3 else mid, func() -> bool: return ev.blotted_n > last,
		func() -> void: most[0] = maxi(most[0], ev.lines.size()))
	_ok(bl.fight.phase == 2 and most[0] == 3 and ev.lines.is_empty() and float(him.reel_t) > 2.5, "LW4 in its last part it writes %d lines, and one blot spoils them all" % most[0])
	bot._teardown()
	var won := {"answers": 0, "misses": 0}
	for i in fights:
		Duels.shift = i
		var pl := Duels.plan_for(d, 2, knobs)
		if pl.is_empty():
			continue
		var prep: Array = [Duels.open_level(pl, int(DbBossBook.boss_pack(pl).level))]
		for how: String in won:
			Writes.all_fights = [0, 0]
			var r := Duels.duel(_world, pl, how, _cfg, 7 + i * 101, prep)
			won[how] += int(bool(r.won))
			print("    fight %d %s: %s in %.0f s, hero %.2f, lord %.2f, taken %d, lines met and blotted %s, %s, parts %s" % [i, how, r.ended, r.seconds, float(r.get("hero", 0.0)), r.hp, int(r.get("taken", 0)), str(Writes.all_fights), str((r.get("seen", {}) as Dictionary).get("results", {})),
				str((r.get("seen", {}) as Dictionary).get("phases", {}))])
	_ok(int(won.answers) > int(won.misses), "LW5 who blots its lines wins %d of %d, who does not %d" % [won.answers, fights, won.misses])
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
