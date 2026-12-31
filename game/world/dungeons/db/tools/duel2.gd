extends "res://world/dungeons/db/tests/test_db_barrow_king.gd"

func _run() -> void:
	vs = DelveBotRun.boot("")
	world = BarrowWorld.new()
	root.add_child(world)
	world.setup(vs)
	world.take(_place(int(vs.valley_map.dungeon_zone().dungeon_seed)))
	var R: Dictionary = DbBossBook.rules()
	var keep := [R.get("plain_min_s"), R.get("blows_apart_s")]
	for game: String in _arg("games").split(","):
		R["plain_min_s"] = 0.0 if game in ["old", "apart"] else keep[0]
		R["blows_apart_s"] = 0.0 if game in ["old", "plain"] else keep[1]
		DbBarrow.rules()["adds_out"] = 99 if game in ["old", "plain", "apart", "new"] else int(game.substr(3, 1))   # out1, out2; out1z: blows not held apart
		DbBarrow.rules()["next_add_s"] = float(game.get_slice("n", 1)) if game.begins_with("out") and game.contains("n") else 6.0      # out1n3: the next after 3 s
		if game.ends_with("z"):
			R["blows_apart_s"] = 0.0
		for reader: String in _arg("readers").split(","):
			var cfg := DelveBotRun.config().duplicate(true)
			if reader == "old":
				cfg["reading"] = {see_s = -100000.0, act_s = 100000.0, at_s = 0.7}
			var won := 0
			var many := maxi(10, int(_arg("fights")))
			for n: int in [7, 1, 2, 3, 4, 5, 6, 8, 9, 10] + range(11, many + 1):
				var r := _duel2(_arg("style") if _arg("style") != "" else "dodge", cfg, n)
				won += int(bool(r.won))
				print("DUEL game %s reader %s seed %d: %s %.0f s king %d%% hero %d%% phase %d kit %d king's %s hurt by %s n %s" % [game, reader, n, "WON" if r.won else "dead", float(r.secs), int(100 * float(r.boss)), ceili(100 * float(r.hero)), int(r.phase), int(r.used), str(r.how), str(r.lost), str(r.nhit)])
			print("TABLE game %s reader %s won %d of %d" % [game, reader, won, many])
	quit(0)


func _duel2(style: String, cfg: Dictionary, seed_n: int) -> Dictionary:
	for q: String in _arg("shield").split(";", false):                  # held:1;arm_s:1.6 (the king's own row, for this run)
		(DbBossBook.def_of("barrow_king").shield as Dictionary)[q.get_slice(":", 0)] = float(q.get_slice(":", 1))
	var pl := DbBarrow.plan_for(int(world.place.seed), String(world.place.found.hall))
	vs.site_dungeon_roster = {source = "region_plan", plans_by_site_id = {pl.site_id: pl}, slots_by_site_id = {pl.site_id: HERE}, near_by_site_id = {pl.site_id: {}}}
	var D: Dictionary = cfg.duels
	var c := cfg.duplicate(true)
	var sk: Dictionary = (D["reader" if style != "stranger" else "stranger"] as Dictionary).duplicate()
	sk.merge((D.styles as Dictionary).get(style, {}), true)
	for more: String in _arg("more").split(";", false):              # read_tell:0.35;draughts:2
		sk[more.get_slice(":", 0)] = float(more.get_slice(":", 1))
	c.skills["duel"] = sk
	var bot := BarrowBot.new(world, String(pl.site_id), "duel", c, {}, seed_n)
	bot._spawn_hero()
	if sk.has("draughts"):
		bot.kit = {"healing_draught": int(sk.draughts)}
	bot.doors_open = true
	world.mount(HERE, 0)
	bot.level = 0
	bot.mem[0] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._hook_best()
	var bl := bot.boss_live()
	var rec := bl.boss_rec()
	var how := {}
	var lost := {}
	var nhit := {}
	var all := [0.0]
	bl.best.enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		if String(ev.attacker_id) == bl.boss_id:
			how[String(ev.result)] = int(how.get(String(ev.result), 0)) + 1
			if _arg("log") != "":
				print("BLOW %.2f %s %s shown %.2f lost %.0f, hero state %d breath %.0f reel %.2f %s, step %.2f" % [bl.best.sim_time, ev.result, rec.get("tell", ""), float(rec.windup_s), float(ev.get("hp_lost", 0.0)), bot.hero.fsm.state, bot.hero.vitals.stamina, float(rec.reel_t), rec.reel_kind, bl.best.cell_to_world(rec.cell).distance_to(bot.hero.global_position)])
		var w := ("king:" + String(rec.get("tell", ""))) if String(ev.attacker_id) == bl.boss_id else String(ev.attacker_id).get_slice("#", 0).get_file()
		if float(ev.get("hp_lost", 0.0)) > 0.0:
			lost[w] = snappedf(float(lost.get(w, 0.0)) + float(ev.hp_lost), 0.1)
			nhit[w] = int(nhit.get(w, 0)) + 1
		all[0] += float(ev.get("hp_lost", 0.0)))
	if bool(sk.get("learns", style != "stranger")):
		vs.submit_sim_command(0, &"site_dungeon_progress", {site_id = pl.site_id, action = "boss_learn", arg = "record"})
	var vary := int(_arg("vary") != "")          # each comes in by another step, at another moment, and strikes at his own pace
	bot.hero.global_position = _by_the_door(-1.0 - vary * 0.35 * (seed_n % 5))
	(bot.skill as Dictionary)["swing_gap_s"] = float(bot.skill.get("swing_gap_s", 0.0)) + vary * 0.07 * (seed_n * 3 % 7)
	bot._dirty = true
	bot._refresh()
	bot._force_id = bl.boss_id
	for _i in 30 + vary * (seed_n * 7 % 11):      # he comes in, and the king rises
		bot._tick(0.05)
	var t0 := bot.t
	var dt := float((cfg.pace as Dictionary).get("fight_dt", 0.05))
	for _round in 16:
		if bot.hero.is_down() or bl.finished:
			break
		bot._ignored.clear()
		var until := bot.t + 20.0
		while bot._foes().is_empty() and not bl.finished and not bot.hero.is_down() and bot.t < until:
			if not bot._close_in(bl.best.cell_to_world(rec.cell), float((cfg.pace as Dictionary).get("walk_mps", 2.6)) * 1.6 * dt):
				break
			bot._tick(dt)
		bot._fight()
	var ai: MonsterAI = rec.ai
	var out := {won = bl.finished and not bot.hero.is_down(), fell = bot.hero.is_down(), secs = (bot.boss_done_at if bot.boss_done_at > 0.0 else bot.t) - t0, hero = bot._frac(), boss = ai.hp / ai.max_hp,
		phase = bl.fight.phase, how = how, lost = lost, nhit = nhit,  used = int(bot.out.supplies_used), cues = bl.cues.map(func(q: Array) -> String: return String(q[0])),
		weapon = bot._arch()}
	bot._teardown()
	SiteDungeonSave.of(vs).shared.erase(String(pl.site_id))      # each comes to a hall where nobody has been
	SiteDungeonSave.of(vs).slots.clear()
	SiteDungeonSave.of(vs).loot_world.clear()                    # nor his hoard been taken
	vs.site_dungeon_roster = {}
	return out


