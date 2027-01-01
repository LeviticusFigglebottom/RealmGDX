extends "res://world/dungeons/db/tests/test_db_lord_bier.gd"
## The one who goes down into a dust sheet (LordSheets), as the numbers go: no picture.
##   LG1  before country number 5 she fights as she did; from then on she goes under
##   LG2  the sheets come near the man and lie there; who stays by hers is struck as it stands up, who goes off is not
##   LG3  struck while it lies she is torn out of it: it costs her health and she reels, and nobody else is hurt
##   LG4  in her last part there are more of them, and unfound she goes down a second time at once
##   LG5  the newcomer who looks for the wreath wins more often than the one who guesses
##   GP1  planted: a blow on her cloth is a blow like any, and LG3 is red
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_sheets.gd [-- --fights=N]

const Sheets := preload("res://world/dungeons/db/lord_sheets.gd")


func _run() -> void:
	var fights := 8
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--fights="):
			fights = a.get_slice("=", 1).to_int()
	var d := DbBossBook.def_of("grey_lady")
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
	var ev: Sheets = bl.event as Sheets
	_ok(not before and after and ev != null, "LG1 from number 5 on she goes under the sheets, before she does not")
	if ev == null:
		quit(1)
		return
	_wakes(bot)
	var mid := _mid(bot)
	var him := bl.boss_rec()
	var ai: MonsterAI = him.ai
	var took := [0]
	var hears := func(info: Dictionary) -> void:
		took[0] += int(String(info.get("attacker_id", "")) == bl.boss_id and String(him.get("stroke", "")) == "from_the_sheet" and String(info.get("result", "")) != "missed" and ev.doing == "rises")
	bl.best.enemy_attack_resolved.connect(hears)
	var seen := [0, INF]
	var looks := func() -> void:
		seen[0] = maxi(seen[0], ev.sheets.size())
		if ev.doing == "lies":
			seen[1] = minf(seen[1], DbBossLive._flat(bl.best.cell_to_world(him.cell as Vector3), bot.hero.global_position))
	var off := mid                                   # a place four metres from the middle
	for k: Vector3i in bot._nodes:
		var q := Vector3(bot._nodes[k])
		if bl.event.in_hall(q) and absf(q.distance_to(mid) * S - 5.0) < 0.6:
			off = q
			break
	for stays: bool in [true, false]:
		var n0: int = ev.rose_n
		var t0: int = took[0]
		_goes_by(bot, 60.0, func() -> Vector3: return mid if stays or not ev.doing in ["lies", "rises"] else off, func() -> bool: return ev.rose_n > n0, looks)
		if stays:
			_ok(seen[0] == 2 and seen[1] < 3.0 and took[0] == t0 + 1, "LG2 %d empty ones beside hers, hers %.1f m from him; who stays is struck" % [seen[0], seen[1]])
		else:
			_ok(ev.rose_n == n0 + 1 and took[0] == t0, "LG2 who goes off is not")
	for planted: bool in [false, true]:
		Sheets.planted_never_found = planted
		ai.hp = ai.max_hp
		ev._shown_own = 0
		var f0: int = ev.found_n
		var t1: int = took[0]
		var r0: int = ev.rose_n
		var once := [-1]
		var did := _goes_by(bot, 60.0, func() -> Vector3: return mid, func() -> bool: return ev.found_n > f0 or ev.rose_n > r0, func() -> void:
			if ev.doing == "lies" and once[0] != ev.times_n:      # (one blow each time she lies there: a shower of them would stagger anybody)
				once[0] = ev.times_n
				bl.best._damage_occupant(him, 1.0, "cut", 0, Vector3.FORWARD, 0, "melee"))
		var reels := float(him.reel_t) if String(him.reel_kind) == "staggered" else 0.0
		if planted:
			_ok(ev.found_n == f0 and took[0] > t1, "GP1 planted: a blow on her cloth is a blow like any, and LG3 is red", str([did.hits, ev.found_n - f0, ev.rose_n - r0, took[0] - t1, ev.times_n, ev.doing, him.reel_kind, him.reel_t, bot.hero.is_down(), DbBossLive._flat(bl.best.cell_to_world(him.cell as Vector3), bot.hero.global_position)]))
		else:
			_ok(ev.found_n == f0 + 1 and ai.hp < ai.max_hp * 0.96 and reels > 1.5 and took[0] == t1 and ev.sheets.is_empty(), "LG3 struck while it lies: it costs her %.0f of %.0f, and she reels %.1f s" % [ai.max_hp - ai.hp, ai.max_hp, reels])
		_goes_by(bot, 4.0, func() -> Vector3: return off)
	Sheets.planted_never_found = false
	ai.hp = ai.max_hp * 0.28
	bl._phases(bl.fight.on_hp(0.5), 0)
	bl._phases(bl.fight.on_hp(0.28), 0)
	seen[0] = 0
	var when: Array = []
	var was := [ev.rose_n]
	_goes_by(bot, 60.0, func() -> Vector3: return off if ev.doing == "rises" else mid, func() -> bool: return when.size() >= 2, func() -> void:
		looks.call()
		if ev.rose_n > int(was[0]):
			was[0] = ev.rose_n
			when.append(bl.best.sim_time))
	_ok(bl.fight.phase == 2 and seen[0] >= 3 and when.size() == 2 and float(when[1]) - float(when[0]) < 11.0, "LG4 in her last part %d empty ones, and unfound she is back after %.1f s" % [seen[0], float(when[1]) - float(when[0]) if when.size() == 2 else -1.0])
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
	_ok(int(won.answers) > int(won.misses), "LG5 who looks for the wreath wins %d of %d, who guesses %d; who learns it there %d" % [won.answers, fights, won.misses, won.learner])
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
