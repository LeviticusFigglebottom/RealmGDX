extends SceneTree
## Combat, row 6: what an answered blow EARNS. test_db_boss_answers says whether each blow of a boss can be held, turned or
## dodged; here the hero does so and then strikes, blow after blow, for as long as he can and still answer the next one.
## Per boss, phase and blow, for a guard, a dodge and a parry:
##   free   seconds from the blow until his arm is his own again
##   next   seconds from the blow until the boss's next one lands
##   cuts   how many of his own land between, and what share of the boss's health they take
## So a phase whose blows give a dodger or a guard nothing is seen in the table, and a boss who only falls because his health
## is low as well. The weapon is the bot's own; his weakness is not known; nobody else of the place stirs.
## godot --headless --path game --script res://world/dungeons/db/tests/measure_boss_openings.gd [-- --only=<boss id>,...] [--tier=N]

const Answers := preload("res://world/dungeons/db/tests/test_db_boss_answers.gd")
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const DT := 1.0 / 60.0
const GUARD_AT := 0.45
const TAKES_S := 4.0                     # no boss waits longer than this between two blows


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _arg(n: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return ""


## The hero has just answered a blow: he strikes until the next one must be answered (`lead` before it lands).
static func after(bot: DelveBot, bl: DbBossLive, how: String, lead: float) -> Dictionary:
	var hero := bot.hero
	var rec := bl.boss_rec()
	var ai: MonsterAI = rec.ai
	var out := {free = -1.0, next = -1.0, cuts = 0, took = 0.0, starved = false}
	var blows: Array[Dictionary] = []
	var note := func(ev: Dictionary) -> void:
		if String(ev.get("attacker_id", "")) == bl.boss_id:
			blows.append(ev)
	bl.best.enemy_attack_resolved.connect(note)
	var hp := ai.hp
	var clock := 0.0
	var began := -1.0
	var takes := 0.7                       # how long one of his own blows binds him: measured on the first
	var hits0 := int(bot.out.swing_hits)
	hero.command(&"block", {"on": false, "dir": &""})
	while clock < TAKES_S and blows.is_empty():
		clock += DT
		var to := bl.best.cell_to_world(rec.cell) - hero.global_position
		hero.face_yaw = atan2(to.x, to.z)
		hero.rotation.y = hero.face_yaw
		var idle := hero.fsm.state == ActionFSM.State.IDLE and hero.fsm.hitstop <= 0.0
		if idle and float(out.free) < 0.0:
			out.free = clock
		if idle and began >= 0.0:
			takes = clock - began
			began = -1.0
		var left := float(rec.hold_t) if float(rec.hold_t) > 0.0 else INF
		if idle and left > takes + lead:
			if hero.vitals.is_winded():
				out.starved = true
			else:
				hero.command(&"attack_press", {"dir": &"auto"})
				hero.command(&"attack_release", {})
				if hero.fsm.state != ActionFSM.State.IDLE:
					began = clock
		elif idle and left <= lead + DT:       # the next one is answered as the first was, so that it is a fight he could go on with
			if how == "dodge":
				hero.dodge(-Vector3(to.x, 0.0, to.z).normalized())
			else:
				hero.command(&"block", {"on": true, "dir": &""})
		bot.call(&"_tick", DT)
		bot.call(&"_land_swing")
	out.next = clock if not blows.is_empty() else INF
	out.cuts = int(bot.out.swing_hits) - hits0
	out.took = maxf(0.0, hp - ai.hp) / ai.max_hp
	bl.best.enemy_attack_resolved.disconnect(note)
	return out


## The moment before the blow at which `how` answers it, or -1.
static func lead_of(bot: DelveBot, bl: DbBossLive, home: Vector3, spot: Vector3, i: int, sh: Dictionary, how: String) -> float:
	if how == "guard":
		var g := Answers.meet(bot, bl, home, spot, i, sh, "guard", GUARD_AT)
		return GUARD_AT if String(g.result) == "blocked" else -1.0
	var works: Array[float] = []
	for lead: float in (Answers.PARRY_AT if how == "parry" else Answers.DODGE_AT):
		var d := Answers.meet(bot, bl, home, spot, i, sh, how, lead)
		if (how == "parry" and String(d.result) == "parried") or (how == "dodge" and bool(d.hit) and float(d.hp) <= 0.0):
			works.append(lead)
	return -1.0 if works.is_empty() else works[works.size() / 2]


func _run() -> void:
	print("== measure_boss_openings ==")
	var cfg := DelveBotRun.config()
	var D: Dictionary = cfg.get("duels", {})
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only := _arg("only").split(",", false)
	var tier := int(_arg("tier"))
	print("| boss | phase | blow | answer | s before | free s | next blow s | cuts | health taken |\n|---|---|---|---|---|---|---|---|---|")
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if (not only.is_empty() and not only.has(String(def.id))) or String(def.get("host", "")) != "":
			continue
		var p := Duels.plan_for(def, tier if tier > 0 else int((D.get("tiers", {}) as Dictionary).get(String(def.id), D.get("tier", 2))), knobs)
		var got: Array = [] if p.is_empty() else Answers.set_up(world, p, Duels.open_level(p, int(DbBossBook.boss_pack(p).get("level", 0))), cfg)
		if got.is_empty():
			print("%s: could not be stood before" % String(def.id))
			continue
		var bot: DelveBot = got[0]
		var bl: DbBossLive = got[1]
		var home := Vector3(bl.boss_rec().cell)
		var spot := bot.hero.global_position
		var sums := {}
		for i in (def.phases as Array).size():
			for sh: Dictionary in Answers.shapes(def, i):
				if String(sh.name) == "gaze":
					continue
				for how: String in ["guard", "dodge", "parry"]:
					var lead := lead_of(bot, bl, home, spot, i, sh, how)
					var s: Array = sums.get_or_add([i, how], [0, 0, 0.0, 0.0])
					if lead < 0.0:
						print("| %s | %d | %s | %s | - | | | | |" % [def.id, i + 1, sh.name, how])
						continue
					var cuts := 0.0
					var took := 0.0
					var a := {}
					for _k in 3:
						Answers.meet(bot, bl, home, spot, i, sh, how, lead)
						a = after(bot, bl, how, lead)
						cuts += float(a.cuts) / 3.0
						took += float(a.took) / 3.0
					s[0] += 1
					s[1] += int(cuts < 0.5)
					s[2] += took
					s[3] += cuts
					print("| %s | %d | %s | %s | %.2f | %.2f | %.2f | %.1f | %.1f %%%s |" % [def.id, i + 1, sh.name, how, lead, a.free, a.next, cuts, 100.0 * took, ", out of wind" if a.starved else ""])
		for k: Array in sums:
			var s: Array = sums[k]
			if int(s[0]) > 0:
				print("  %s, phase %d, %s: %d blows answered, %d of them earn nothing, %.1f cuts and %.1f %% of his health a blow" % [def.id, int(k[0]) + 1, k[1], s[0], s[1], float(s[3]) / float(s[0]), 100.0 * float(s[2]) / float(s[0])])
		print("  %s: a %s, %s in the hero's hand, %.0f health" % [String(def.id), String(bl.boss_rec().species), bot._arch(), (bl.boss_rec().ai as MonsterAI).max_hp])
		bot._teardown()
	world.release()
	root.remove_child(world)
	world.free()
	print("measure_boss_openings: done")
	quit(0)
