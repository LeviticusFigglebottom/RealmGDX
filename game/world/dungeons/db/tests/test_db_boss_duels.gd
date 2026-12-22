extends SceneTree
## Cloud DB play, item 3 (docs/cloud/db/BOSSES.md "Duels"): every boss of bosses.json fought in its own room by the same
## hero (a hero fit for the site's tier, his kit and weapon the same) twice:
##   the reader    knows the weakness (the record or survivor used), reads its tells, answers them, breaks its ward,
##                 steps out from under stones and off fire, turns from a gaze: he wins
##   the stranger  same body, same gear; reads no tell and never raises his guard: he loses
##   DD1 the reader beats each boss (the best of three seeds is not asked: each boss has one seed, bots.json duels)
##   DD2 the stranger loses to each boss
##   DD3 no boss is only a number: in the reader's fight it passed through every phase, showed a signature tell, and did
##       something with its room or offered another way out
##   DD4 the reader's fight lasts between duels.seconds
## Planted faults: DF1 a boss with no damage in its blows loses to the stranger (DD2 names it); DF2 a boss with one phase
## and no room, no ending is caught by DD3.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_boss_duels.gd [-- --only=<boss id>,...] [--tier=N]

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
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
			var rec := SiteDungeonRecord.from_dict({site_id = "duel_%s" % String(def.id), seed = 4000 + s * 131, kind = String(kind), tier = tier})
			var p := SiteDungeonPlanner.plan(rec, knobs)
			if String(DbBossBook.pick(p).get("id", "")) == String(def.id):
				return _alone(p)
	# no kind has it as its own: the first kind that lists it, its body set
	for kind: Variant in def.get("kinds", []):
		var rec := SiteDungeonRecord.from_dict({site_id = "duel_%s" % String(def.id), seed = 4131, kind = String(kind), tier = tier})
		var p := SiteDungeonPlanner.plan(rec, knobs)
		var pk := DbBossBook.boss_pack(p)
		for body: Variant in SiteDungeonPlanner.species_within(def.get("bodies", []), tier + 2):
			pk["species"] = String(body)
			if String(DbBossBook.pick(p).get("id", "")) == String(def.id):
				return _alone(p)
	return {}


static func _alone(p: Dictionary) -> Dictionary:
	(p.occupants as Dictionary).packs = [DbBossBook.boss_pack(p)]
	return p


## One duel. {won, seconds, hp, phase, phases, sigs, rooms, ends, ended}
static func duel(world: DelveBotWorld, plan0: Dictionary, reader: bool, cfg: Dictionary, seed_v: int) -> Dictionary:
	var w0 := Time.get_ticks_msec()
	var plan := plan0.duplicate(true)
	plan.site_id = "%s_%s" % [String(plan0.site_id), "reader" if reader else "stranger"]
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = 1 if reader else 2}])
	var c := cfg.duplicate(true)
	var D: Dictionary = cfg.get("duels", {})
	(c.skills as Dictionary)["duel"] = D.get("reader" if reader else "stranger", {})
	var bot := DelveBot.new(world, String(plan.site_id), "duel", c, {}, seed_v)
	bot._spawn_hero()
	var lv := int(DbBossBook.boss_pack(plan).get("level", 0))
	var out := {won = false, seconds = 0.0, hp = 0.0, phase = 0, phases = 0, sigs = {}, rooms = {}, ends = 0, ended = "no_level", weapon = bot._arch()}
	if not bot._enter_level(lv, ""):
		bot._teardown()
		return out
	var bl := bot.boss_live()
	if bl == null or bl.boss_rec().is_empty():
		out.ended = "no_boss"
		bot._teardown()
		return out
	if reader:
		var src := String(((bl.card.def as Dictionary).weakness as Dictionary).from[0])
		world.session.submit_sim_command(bot.pslot, &"site_dungeon_progress", {site_id = String(plan.site_id), action = "boss_learn", arg = src})
	# he stands in the boss's room, some way from it
	var room := String(bl.card.room)
	var foe := bl.best.cell_to_world(bl.boss_rec().cell)
	var pts: Array = bot._room_cells.get(room, [])
	var at := Vector3.INF
	for k: Vector3i in pts:
		var w := bot._world_of(bot._nodes[k])
		if not at.is_finite() or absf(w.distance_to(foe) - 5.0) < absf(at.distance_to(foe) - 5.0):
			at = w
	if not at.is_finite():
		# the arena is behind a door still shut on this level: he is set at its middle and floods from there
		at = bl._centre_world()
	bot.hero.global_position = at
	bot._dirty = true
	bot._refresh()
	bot._force_id = bl.boss_id
	var w1 := Time.get_ticks_msec()
	var t0 := bot.t
	for _round in 12:
		if bot.hero.is_down() or bl.finished:
			break
		bot._ignored.clear()
		# a wide hall: he walks up to it when it has not come to him
		var dt := float((cfg.get("pace", {}) as Dictionary).get("fight_dt", 0.05))
		var walk_until := bot.t + 20.0
		while bot._foes().is_empty() and not bl.finished and not bot.hero.is_down() and bot.t < walk_until:
			if not bot._close_in(bl.best.cell_to_world(bl.boss_rec().cell), float((cfg.pace as Dictionary).get("walk_mps", 2.6)) * 1.6 * dt):
				break
			bot._tick(dt)
		bot._fight()
		if not is_instance_valid(bl) or bot.level != lv or int(bot.out.retreats) > 0:
			break
	for cue_v: Variant in bl.cues:
		var w := String((cue_v as Array)[0])
		if w.begins_with("tell_"):
			out.sigs[w.trim_prefix("tell_")] = true
	for ph: Variant in (bl.card.def as Dictionary).get("phases", []):
		for a: Variant in (ph as Dictionary).get("room", []):
			out.rooms[String(a)] = true
	var st := bl.state()
	out.phase = bl.fight.phase
	out.phases = bl.fight.phases().size()
	out.ends = ((bl.card.def as Dictionary).get("endings", []) as Array).size()
	out.won = bl.finished and not bot.hero.is_down()
	out.seconds = bot.t - t0
	out.hp = float(st.hp) / maxf(float(st.max_hp), 1.0)
	out.ended = "won" if out.won else ("fell" if bot.hero.is_down() else "stood")
	out["hero"] = bot._frac()
	out["used"] = int(bot.out.supplies_used)
	out["hits"] = int(bot.out.swing_hits)
	out["taken"] = int(bot.out.blows_taken)
	if OS.get_environment("REALM_BOTS_VERBOSE") == "1":
		print("    %s %s: %d ms, mount+refresh %d ms, %s" % [String(plan.site_id), String(out.ended), Time.get_ticks_msec() - w0, w1 - w0, str(bot.prof)])
	bot._teardown()
	return out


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
	var lost: Array = []
	var beat: Array = []
	var numb: Array = []
	var slow: Array = []
	var n := 0
	var band: Array = D.get("seconds", [15, 240])
	print("| boss | body | tier | reader | seconds | hero left | supplies | phases | signatures | room | ways out | stranger | boss left |\n|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if not only.is_empty() and not only.has(String(def.id)):
			continue
		var tr := tier if tier > 0 else int((D.get("tiers", {}) as Dictionary).get(String(def.id), D.get("tier", 2)))
		var p := plan_for(def, tr, knobs)
		if p.is_empty():
			lost.append("%s:no_plan" % String(def.id))
			continue
		n += 1
		var a := duel(world, p, true, cfg, int(D.get("seed", 7)))
		var b := duel(world, p, false, cfg, int(D.get("seed", 7)))
		print("| %s | %s | %d | %s | %.0f | %d%% | %d | %d/%d | %s | %s | %d | %s (%.0f s) | %d%% |" % [String(def.id), String(DbBossBook.boss_pack(p).species), tr,
			String(a.ended), float(a.seconds), int(100.0 * float(a.get("hero", 0.0))), int(a.get("used", 0)), int(a.phase) + 1, int(a.phases), " ".join(PackedStringArray((a.sigs as Dictionary).keys())),
			" ".join(PackedStringArray((a.rooms as Dictionary).keys())), int(a.ends), String(b.ended), float(b.seconds), int(100.0 * float(b.hp))])
		if not bool(a.won):
			lost.append("%s:%s boss %d%%" % [String(def.id), String(a.ended), int(100.0 * float(a.hp))])
		if String(b.ended) != "fell":
			beat.append("%s:%s" % [String(def.id), String(b.ended)])
		if only_a_number(def, a):
			numb.append(String(def.id))
		if float(a.seconds) < float(band[0]) or float(a.seconds) > float(band[1]):
			slow.append("%s:%.0f" % [String(def.id), float(a.seconds)])
	_ok(lost.is_empty() and n > 0, "DD1 the one who reads it beats every boss (%d)" % n, str(lost))
	_ok(beat.is_empty() and n > 0, "DD2 the one who does not loses to every boss", str(beat))
	_ok(numb.is_empty(), "DD3 no boss is only a number: every phase, a signature, its room or a way out", str(numb))
	_ok(slow.is_empty(), "DD4 a won fight lasts %d to %d s" % [int(band[0]), int(band[1])], str(slow))
	# planted: a boss that cannot hurt, and one that is only health
	var toy: Dictionary = (DbBossBook.data().bosses as Array)[2]
	var pt := plan_for(toy, 1, knobs)
	var keep: Array = [(toy.phases as Array).duplicate(true)]
	for ph: Dictionary in toy.phases:
		ph.damage_k = 0.0
	var weak := duel(world, pt, false, cfg, 7)
	toy.phases = keep[0]
	_ok(String(weak.ended) != "fell", "DF1 planted: a boss whose blows weigh nothing does not fell the stranger (DD2 would name it)", String(weak.ended))
	_ok(only_a_number({phases = [{at = 1.0, sig = "heavy", room = []}], endings = []}, {phase = 0, sigs = {heavy = true}, rooms = {}, ends = 0}), "DF2 planted: one phase, no room, no way out is only a number")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
