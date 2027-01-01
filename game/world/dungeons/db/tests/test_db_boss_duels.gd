extends SceneTree
## Cloud DB play, item 3 (docs/cloud/db/BOSSES.md "Duels"): every boss of bosses.json fought in its own room, its
## escort with it, by the same hero (fit for the site's tier, his kit and weapon the same), four times (bots.json duels):
##   three readers know the weakness and heed the tells, each with one answer: parry, dodge, guard (what is shown in
##                 the unguardable colour they all dodge); they break a ward, step out from under stones and off fire
##   the stranger  same body, same gear; reads no tell and never raises his guard
##   DD1 each reader beats each boss      DD2 the stranger loses to each boss      (a fight that goes the other way is fought
##       twice more in other halls, and most of the three decide: _again)
##   DD3 no boss is only a number: in a won fight it passed through every phase and showed a signature or a named
##       stroke, and it does something with its room or offers another way out
##   DD4 a won fight lasts between duels.seconds
##   DD5 the false strokes of the later phases are seen      DD6 a gaze has its two answers: the guard and the turned face
##   DD7 no part of a won fight ends before its great blow has been shown as often as rules.heard asks (a lord with a hall of his own event
##       counts otherwise)      DF7 planted: with his health alone to end a part, one does
## Planted faults: DF1 a boss whose blows weigh nothing does not fell the stranger; DF2 one phase, no room and no ending
## is only a number.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_boss_duels.gd [-- --only=<boss id>,...] [--tier=N] [--shift=N]   (shift: other halls and other draws, to tell a rule from luck)

const SLOT := 1
const STYLES := ["parry", "dodge", "guard"]
static var shift := 0
static var _nth := 0

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(2700.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 2700 s")
		quit(2))
	_run.call_deferred()


func _arg(n: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return ""


## A plan whose boss is `def`, at `tier`, its boss pack alone in the place ({} when no seed gives one).
static func plan_for(def: Dictionary, tier: int, knobs: Dictionary) -> Dictionary:
	for kind: Variant in def.get("kinds", []):
		var own := String(SiteJudge.row(String(kind)).get("boss", ""))
		if own != String(def.id) and own != "":
			continue
		for s in range(1, 9):
			var rec := SiteDungeonRecord.from_dict({site_id = "duel_%s" % String(def.id), seed = 4000 + s * 131 + shift * 7919, kind = String(kind), tier = tier})
			var p := SiteDungeonPlanner.plan(rec, knobs)
			if String(DbBossBook.pick(p).get("id", "")) == String(def.id):
				return _alone(p)
	# no kind has it as its own: the first kind that lists it, its body set
	for kind: Variant in def.get("kinds", []):
		var rec := SiteDungeonRecord.from_dict({site_id = "duel_%s" % String(def.id), seed = 4131 + shift * 7919, kind = String(kind), tier = tier})
		var p := SiteDungeonPlanner.plan(rec, knobs)
		var pk := DbBossBook.boss_pack(p)
		for body: Variant in SiteDungeonPlanner.species_within(def.get("bodies", []), tier + 2):
			pk["species"] = String(body)
			if String(DbBossBook.pick(p).get("id", "")) == String(def.id):
				return _alone(p)
	return {}


## The boss's level with every door on it open: whoever stands before him has opened the way (and a dweller of today walks
## through a shut one: the PC's fix-foes-come).
static func open_level(p: Dictionary, lv: int) -> Dictionary:
	var ids: Array = (SiteDungeonBuilder.build_level(p, lv).get("blockers", []) as Array).map(func(b: Dictionary) -> String: return String(b.id))
	return ValleySiteDungeons.prepare(p, lv, ids, false, [], {})


static func tr_of(job: Dictionary) -> int:
	return int(job.tier)


## More won than lost.
static func most(fights: Array) -> bool:
	return fights.count(true) * 2 > fights.size()


## The same boss and the same answer twice more, in other halls and with other draws: `had` and whether each was won. One
## fight is a draw of the hall and of who calls whom when; the rule is that he who reads wins most of them. (Measured
## 23 December over three halls: 69 of 72 won, the three lost by three different bosses.)
static func _again(world: DelveBotWorld, def: Dictionary, tier: int, style: String, cfg: Dictionary, knobs: Dictionary, had: Array) -> Array:
	var was := shift
	var out := had.duplicate()
	for k in [1, 2]:
		shift = was + k
		var p := plan_for(def, tier, knobs)
		if not p.is_empty():
			var prep: Array = [open_level(p, int(DbBossBook.boss_pack(p).get("level", 0)))]
			out.append(bool(duel(world, p, style, cfg, int((cfg.get("duels", {}) as Dictionary).get("seed", 7)) + shift * 101, prep).won))
	shift = was
	return out


static func _alone(p: Dictionary) -> Dictionary:
	(p.occupants as Dictionary).packs = [DbBossBook.boss_pack(p)]
	return p


## One duel. {won, seconds, hp, phase, phases, sigs, rooms, ends, ended}
static func duel(world: DelveBotWorld, plan0: Dictionary, style: String, cfg: Dictionary, seed_v: int, prep: Array = []) -> Dictionary:
	var reader := style != "stranger"
	var w0 := Time.get_ticks_msec()
	var plan := plan0.duplicate(true)
	_nth += 1                                   # a place of its own each time: the save remembers who was slain and how far a fight had come
	plan.site_id = "%s_%s_%d" % [String(plan0.site_id), style, _nth]
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	var c := cfg.duplicate(true)
	var D: Dictionary = cfg.get("duels", {})
	var sk: Dictionary = (D.get("reader" if reader else "stranger", {}) as Dictionary).duplicate()
	sk.merge((D.get("styles", {}) as Dictionary).get(style, {}), true)
	(c.skills as Dictionary)["duel"] = sk
	var bot := DelveBot.new(world, String(plan.site_id), "duel", c, {}, seed_v)
	bot._spawn_hero()
	if sk.has("draughts"):
		bot.kit = {"healing_draught": int(sk.draughts)}
	var lv := int(DbBossBook.boss_pack(plan).get("level", 0))
	var out := {won = false, seconds = 0.0, hp = 0.0, phase = 0, phases = 0, sigs = {}, rooms = {}, ends = 0, ended = "no_level", weapon = bot._arch()}
	# the level is prepared once a boss (the workers do it) and stands anew for each duel
	if not prep.is_empty():
		var pr: Dictionary = (prep[0] as Dictionary).duplicate()
		for k: String in ["roster", "best_pre", "occupants", "pack_bodies"]:
			if pr.get(k) is Array or pr.get(k) is Dictionary:
				pr[k] = pr[k].duplicate(true)
		world.site_dungeons._pending[SLOT] = {lv: {level = lv, plan = plan, task = -1, out = [pr], slain = [], steps = null, ctx = {}, ready = false}}
	if world.mount(SLOT, lv) == null:
		bot._teardown()
		return out
	bot.level = lv
	bot.doors_open = true
	bot.mem[lv] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	bot._hook_best()
	var bl := bot.boss_live()
	if bl == null or bl.boss_rec().is_empty():
		out.ended = "no_boss"
		bot._teardown()
		return out
	# what he saw and what it left open, blow by blow, off the fight itself: how long each stroke stood on the body before it
	# landed (a false one: since it turned), and how long the lord then stood open
	var seen := {turned = -1.0, tells = [], opens = [], results = {}}
	bl.cue.connect(func(k: String, _s: String, _v: String) -> void:
		if k.begins_with("tell_") or k.begins_with("stroke_"):
			seen.turned = bl.best.sim_time)
	bl.best.enemy_attack_resolved.connect(func(info: Dictionary) -> void:
		var r := bl.boss_rec()
		if r.is_empty() or String(info.get("attacker_id", "")) != bl.boss_id:
			return
		var from := maxf(float(r.get("windup_at", 0.0)), float(seen.turned))
		(seen.tells as Array).append([String(r.get("tell", "")), snappedf(bl.best.sim_time - from, 0.01)])
		var res := String(info.get("result", ""))
		seen.results[res] = int((seen.results as Dictionary).get(res, 0)) + 1
		(seen.opens as Array).append([res, snappedf(float(r.reel_t), 0.01)]))
	seen["deeds"] = []                            # what he did beside his strokes, and when
	bl.cue.connect(func(k: String, _s: String, _v: String) -> void:
		if k in ["gives_ground", "goes_back", "charge", "roof_down", "wall"] or k.begins_with("piece_"):
			(seen.deeds as Array).append("%s@%.0f" % [k, bot.t - float(seen.get("t0", bot.t))]))
	seen["phases"] = {}                          # when each phase began (the first at 0)
	bl.cue.connect(func(_k: String, _s: String, _v: String) -> void:
		var ph := str(bl.fight.phase)
		if not (seen.phases as Dictionary).has(ph):
			seen.phases[ph] = snappedf(bot.t - float(seen.get("t0", bot.t)), 0.1))
	out["seen"] = seen
	if reader and bool(sk.get("learns", true)):
		var src := String(((bl.card.def as Dictionary).weakness as Dictionary).from[0])
		world.session.submit_sim_command(bot.pslot, &"site_dungeon_progress", {site_id = String(plan.site_id), action = "boss_learn", arg = src})
	# he stands in the boss's room, some way from it
	var room := String(bl.card.room)
	var foe := bl.best.cell_to_world(bl.boss_rec().cell)
	bot.hero.global_position = bl._centre_world()
	bot._dirty = true
	bot._refresh()
	var at := Vector3.INF
	for k: Vector3i in bot._room_cells.get(room, []):
		var w := bot._world_of(bot._nodes[k])
		if bl.best.wall_between(bl.best.world_to_cell(w), bl.best.world_to_cell(foe)):
			continue
		if not at.is_finite() or absf(w.distance_to(foe) - 5.0) < absf(at.distance_to(foe) - 5.0):
			at = w
	if at.is_finite():
		bot.hero.global_position = at
	if style == "gaze":
		out["gaze"] = _three_gazes(bot, bl)
		bot._teardown()
		return out
	if bl.event is LordRoost:                    # it is not there yet: he goes to the middle, and does not put it back
		bot.hero.global_position = bl._centre_world()
		for _i in 600:
			bot._tick(0.05)
			if (bl.event as LordRoost).mode == "ground":
				break
	bot._force_id = bl.boss_id
	var w1 := Time.get_ticks_msec()
	var t0 := bot.t
	seen["t0"] = t0
	for _round in (80 if bl.event != null else 12):          # (one that flies breaks the fight off again and again)
		if bot.hero.is_down() or bl.finished:
			break
		bot._ignored.clear()
		# a wide hall: he walks up to it when it has not come to him
		var dt := float((cfg.get("pace", {}) as Dictionary).get("fight_dt", 0.05))
		var walk_until := bot.t + 20.0
		while bot._foes().is_empty() and not bl.finished and not bot.hero.is_down() and bot.t < walk_until:
			if bl.event is LordRoost and (bl.event as LordRoost).mode != "ground":      # it is in the air
				if not bot._hides(dt) and bot._burning_underfoot():
					bot._boss_moves(dt)
				bot._tick(dt)
				continue
			if not bot._close_in(bl.best.cell_to_world(bl.boss_rec().cell), float((cfg.pace as Dictionary).get("walk_mps", 2.6)) * 1.6 * dt):
				break
			bot._tick(dt)
		var why := "%d foes" % bot._foes().size()
		bot._fight()
		if OS.get_environment("REALM_BOTS_VERBOSE") == "1" and not bl.boss_rec().is_empty():
			var rr := bl.boss_rec()
			var bw := bl.best.cell_to_world(rr.cell)
			print("    round t=%.1f %s hero %.0f boss %.0f st %s dist %.1f dy %.1f reach %s node %s blows %d/%d blocked %d parried %d lost_unexpl %.0f swings %d/%d" % [bot.t - t0, why, bot.hero.hp, (rr.ai as MonsterAI).hp, str((rr.ai as MonsterAI).state),
				bw.distance_to(bot.hero.global_position), bw.y - bot.hero.global_position.y, str(bot._can_reach(bw)), str(bot._nodes.has(bot._key_of(bw))), int(bot.out.blows_taken), bl.swing_n, int(bot.out.blows_blocked), int(bot.out.blows_parried), float(bot.out.unexplained_hp), int(bot.out.swing_hits), int(bot.out.swings)])
		if not is_instance_valid(bl) or bot.level != lv or int(bot.out.retreats) > 0:
			break
	for cue_v: Variant in bl.cues:
		var w := String((cue_v as Array)[0])
		if w.begins_with("tell_") or w.begins_with("stroke_"):
			out.sigs[w.get_slice("_", 1)] = true
	for ph: Variant in (bl.card.def as Dictionary).get("phases", []):
		for a: Variant in (ph as Dictionary).get("room", []):
			out.rooms[String(a)] = true
	var st := bl.state()
	out.phase = bl.fight.phase
	out.phases = bl.fight.phases().size()
	out.ends = ((bl.card.def as Dictionary).get("endings", []) as Array).size()
	out.won = bot.boss_done_at > 0.0 or (bl.finished and not bot.hero.is_down())   # (his household may still be about)
	out.seconds = (bot.boss_done_at if bot.boss_done_at > 0.0 else bot.t) - t0
	out.hp = float(st.hp) / maxf(float(st.max_hp), 1.0)
	out.ended = "won" if out.won else ("fell" if bot.hero.is_down() else "stood")
	out["hero"] = bot._frac()
	out["used"] = int(bot.out.supplies_used)
	out["turned"] = bl.turned_n
	if bl.event != null:
		out["hall"] = bl.event.pieces.state.duplicate()
	if bl.event == null and not bl.hosted:
		out["parts"] = bl.parts + [bl._part()]
	out["hits"] = int(bot.out.swing_hits)
	out["taken"] = int(bot.out.blows_taken)
	if OS.get_environment("REALM_BOTS_VERBOSE") == "1":
		print("    %s %s: %d ms, mount+refresh %d ms, %s" % [String(plan.site_id), String(out.ended), Time.get_ticks_msec() - w0, w1 - w0, str(bot.prof)])
	bot._teardown()
	return out


## The boss's gaze met three ways: {open, guard, away: [health lost, share of the wind left]}.
static func _three_gazes(bot: DelveBot, bl: DbBossLive) -> Dictionary:
	var got := {}
	var hero := bot.hero
	bl.best._rows = [{slot = bot.pslot, actor = hero, untouchable = false}]
	for how: String in ["open", "guard", "away"]:
		var to := bl.best.cell_to_world(bl.boss_rec().cell) - hero.global_position
		hero.face_yaw = atan2(to.x, to.z) + (PI if how == "away" else 0.0)
		hero.vitals.hp = hero.vitals.max_hp
		hero.vitals.stamina = hero.vitals.max_stamina
		if how == "guard":
			hero.command(&"block", {"on": true, "dir": &""})
		var w0 := hero.vitals.stamina
		bl._gaze(bl.boss_rec())
		got[how] = [hero.vitals.max_hp - hero.vitals.hp, hero.vitals.stamina / w0]
		if how == "guard":
			hero.command(&"block", {"on": false, "dir": &""})
			for _i in 20:
				bot._tick(0.05)
	return got


static func gazes_fair(g: Dictionary) -> bool:
	return not g.is_empty() and float(g.open[0]) > 0.0 and float(g.guard[0]) <= 0.0 and float(g.guard[1]) < 0.9 and float(g.away[0]) <= 0.0 and float(g.away[1]) >= 0.99


## The parts that ended before they had shown what they owe ([which, shown, owed, let go, roof] each). One in which the roof came down on him is
## none: what the room does to him counts always (DbBossLive._heard_out; 1 January: pillar_troll and roost_dragon, 4 parts of 234).
static func too_soon(parts: Array, shows: Array) -> Array:
	return parts.filter(func(r: Array) -> bool: return int(r[0]) >= 0 and bool(r[2]) and not bool(r[4]) and int(r[1]) < int(shows[mini(int(r[0]), shows.size() - 1)]))


static func only_a_number(def: Dictionary, r: Dictionary) -> bool:
	return int(r.phase) + 1 < (def.get("phases", []) as Array).size() or (def.get("phases", []) as Array).size() < 2 \
		or (r.sigs as Dictionary).is_empty() or ((r.rooms as Dictionary).is_empty() and int(r.ends) == 0)


func _run() -> void:
	print("== test_db_boss_duels ==")
	var cfg := DelveBotRun.config()
	var D: Dictionary = cfg.get("duels", {})
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only := _arg("only").split(",", false)
	var tier := int(_arg("tier")) if _arg("tier") != "" else 0
	shift = _arg("shift").to_int()
	var lost: Array = []
	var beat: Array = []
	var numb: Array = []
	var slow: Array = []
	var feints := [0, 0]                       # bosses that may, false strokes seen
	var stares: Array = []
	var stared := 0
	var cut: Array = []                        # parts that ended unheard
	var told := 0
	var let_go := 0                            # parts given up on because the blow never came (FLOOR_AT_MOST_S)
	var unheard := 0                           # ... with the rule away
	var shows: Array = DbBossBook.rules().get("heard", [])
	var n := 0
	var band: Array = D.get("seconds", [15, 240])
	print("| boss | body | tier | parry | dodge | guard | phases | signatures | room | ways out | stranger |\n|---|---|---|---|---|---|---|---|---|---|---|")
	var jobs: Array = []
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if (not only.is_empty() and not only.has(String(def.id))) or String(def.get("host", "")) != "":
			continue                                  # a hosted boss (the vault's warden) is fought in his host's own test
		var tr := tier if tier > 0 else int((D.get("tiers", {}) as Dictionary).get(String(def.id), D.get("tier", 2)))
		var p := plan_for(def, tr, knobs)
		if p.is_empty():
			lost.append("%s:no_plan" % String(def.id))
			continue
		jobs.append({def = def, plan = p, tier = tr, out = [{}], task = -1})
	for ji in jobs.size():
		# the workers prepare this level and the next: all 25 at once held more than 3 GB
		for k in range(ji, mini(ji + 2, jobs.size())):
			var next: Dictionary = jobs[k]
			if int(next.task) < 0:
				var out: Array = next.out
				var p: Dictionary = next.plan
				var lv := int(DbBossBook.boss_pack(p).get("level", 0))
				next.task = WorkerThreadPool.add_task(func() -> void:
					out[0] = open_level(p, lv))
		var job: Dictionary = jobs[ji]
		WorkerThreadPool.wait_for_task_completion(int(job.task))
		var def: Dictionary = job.def
		n += 1
		var cells: Array[String] = []
		var best_r := {}
		var turned := 0
		for style: String in STYLES:
			var a := duel(world, job.plan, style, cfg, int(D.get("seed", 7)) + shift * 101, job.out)
			turned += int(a.get("turned", 0))
			if bool(a.won) and a.has("parts"):
				told += (a.parts as Array).size()
				let_go += (a.parts as Array).filter(func(r: Array) -> bool: return bool(r[3])).size()
				if not too_soon(a.parts, shows).is_empty():
					cut.append("%s/%s:%s" % [String(def.id), style, str(a.parts)])
				if unheard == 0:
					DbBossLive.planted_unheard = true
					unheard += too_soon(duel(world, job.plan, style, cfg, int(D.get("seed", 7)) + shift * 101, job.out).get("parts", []), shows).size()
					DbBossLive.planted_unheard = false
			cells.append("%s %.0f s, %d%% left, %d used" % [String(a.ended), float(a.seconds), int(100.0 * float(a.get("hero", 0.0))), int(a.get("used", 0))])
			if not bool(a.won):
				var fights := _again(world, def, tr_of(job), style, cfg, knobs, [false])
				print("     again, %s/%s in two other halls: %s" % [String(def.id), style, str(fights.slice(1))])
				if not most(fights):
					lost.append("%s/%s:%s boss %d%%, and again" % [String(def.id), style, String(a.ended), int(100.0 * float(a.hp))])
			elif best_r.is_empty():
				best_r = a
			if bool(a.won) and (float(a.seconds) < float(band[0]) or float(a.seconds) > float(band[1])):
				slow.append("%s/%s:%.0f" % [String(def.id), style, float(a.seconds)])
			if best_r.is_empty() and style == STYLES.back():
				best_r = a
		if (def.phases as Array).any(func(p: Dictionary) -> bool: return p.has("feint")) and int(job.tier) >= 2:
			feints[0] += 1
			feints[1] += turned
		if (def.phases as Array).any(func(p: Dictionary) -> bool: return String(p.get("sig", "")) == "gaze"):
			stared += 1
			var gz: Dictionary = duel(world, job.plan, "gaze", cfg, 7, job.out).get("gaze", {})
			if not gazes_fair(gz):
				stares.append("%s:%s" % [String(def.id), str(gz)])
		var b := duel(world, job.plan, "stranger", cfg, int(D.get("seed", 7)) + shift * 101, job.out)
		jobs[ji] = {task = 0}                      # the level goes with its duels
		print("| %s | %s | %d | %s | %s | %s | %d/%d | %s | %s | %d | %s %.0f s, boss %d%% |" % [String(def.id), String(DbBossBook.boss_pack(job.plan).species), int(job.tier),
			cells[0], cells[1], cells[2], int(best_r.phase) + 1, int(best_r.phases), " ".join(PackedStringArray((best_r.sigs as Dictionary).keys())),
			" ".join(PackedStringArray((best_r.rooms as Dictionary).keys())), int(best_r.ends), String(b.ended), float(b.seconds), int(100.0 * float(b.hp))])
		if String(b.ended) != "fell" and most(_again(world, def, tr_of(job), "stranger", cfg, knobs, [true])):
			beat.append("%s:%s" % [String(def.id), String(b.ended)])
		if only_a_number(def, best_r):
			numb.append(String(def.id))
	_ok(lost.is_empty() and n > 0, "DD1 whoever reads it beats every boss (%d), by parry, by dodge and by guard" % n, str(lost))
	_ok(beat.is_empty() and n > 0, "DD2 the one who does not loses to every boss", str(beat))
	_ok(numb.is_empty(), "DD3 no boss is only a number: every phase, a signature, its room or a way out", str(numb))
	_ok(slow.is_empty(), "DD4 a won fight lasts %d to %d s" % [int(band[0]), int(band[1])], str(slow))
	_ok(feints[0] == 0 or feints[1] > 0 or not only.is_empty(), "DD5 false strokes come in the fights (%d in the duels of %d bosses that have one)" % [feints[1], feints[0]])
	_ok(stares.is_empty(), "DD6 a gaze (%d bosses): met openly it hurts, a raised guard gives up wind and no health, a turned face nothing" % stared, str(stares))
	_ok(too_soon([[0, 1, true, false, false]], [2]).size() == 1 and too_soon([[0, 1, true, false, true]], [2]).is_empty(), "DF7 planted: a part cut short by blows is named, by the roof is not")
	if told > 0:
		_ok(cut.is_empty() and let_go * 10 <= told, "DD7 none of %d parts ended before its great blow was shown (%d given up on, a tenth at most)" % [told, let_go], str(cut))
		_ok(unheard > 0, "DF7 planted: with his health alone to end it, a part is over unheard")
	_ok(not gazes_fair({open = [20.0, 0.5], guard = [20.0, 0.5], away = [0.0, 1.0]}), "DF3 planted: a gaze that hurts through the guard is named")
	# planted: a boss that cannot hurt, and one that is only health
	var toy := DbBossBook.def_of("bandit_captain")
	var pt := plan_for(toy, 1, knobs)
	var keep: Array = [(toy.phases as Array).duplicate(true)]
	for ph: Dictionary in toy.phases:
		ph.damage_k = 0.0
		ph.room = []
	DbBossBook.boss_pack(pt)["escort"] = [0, 0]
	var weak := duel(world, pt, "stranger", cfg, 7)
	toy.phases = keep[0]
	_ok(String(weak.ended) != "fell", "DF1 planted: a boss whose blows weigh nothing does not fell the stranger (DD2 would name it)", String(weak.ended))
	_ok(most([false, true, true]) and not most([false, true, false]) and not most([false, false, true]), "DF4 planted: one won again of two does not make up for the first lost")
	_ok(only_a_number({phases = [{at = 1.0, sig = "heavy", room = []}], endings = []}, {phase = 0, sigs = {heavy = true}, rooms = {}, ends = 0}), "DF2 planted: one phase, no room, no way out is only a number")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
