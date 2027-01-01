extends SceneTree
## Cloud DB: a lord's fall is told, shown and remembered, each in his own way (LordFall, bosses.json `fall`, boss_text.json `fallen`).
##   LF1 every lord has a fall, and words of his own for his people, the nearest town and the slayer's page; none are shared, none holds
##       an open token; planted: a lord without them is named by the lint
##   LF2 his last blow: one telling, at once, with how he falls and what becomes of his people in it, before the line of what he leaves
##   LF3 "fall": who came at his word lies with him. "run": they leave the hall, strike at nobody and are gone; planted: "stay", they do not
##   LF4 one who is struck as he runs turns and fights
##   LF5 the lights that sink come back as they were; the glow goes
##   LF6 remembered: his deed is written down, the page is his own; the nearest town speaks of him, once at a greeting; no other town does,
##       and none after a month
##   LF7  what warns of a blow that is no lord's is a sign too, each time it comes, with the time until it lands; the plain line keeps its pause
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_fall.gd [-- only=<lord> | part=<k>/<n>]

const SLOT := 1
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const TOWN := 7

var _passed := 0
var _failed := 0
var _knobs := {}


func _ok(cond: bool, label: String) -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s" % ["PASS" if cond else "FAIL", label])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	_knobs = DungeonRoster.resolve_knobs({})
	_words()
	var b := DungeonBestiary.new()
	var got := [[], []]
	b.notice_sign.connect(func(t: String, lands_s: float) -> void: got[0].append([t, lands_s]))
	b.notice.connect(func(t: String) -> void: got[1].append(t))
	for k in 3:
		b._say_sign("stir", "x", 1.5)
		b._say("web", "y")                      # (planted: a line that is no sign)
		b.sim_time += 2.0
	_ok(got[0] == [["x", 1.5], ["x", 1.5], ["x", 1.5]] and got[1] == ["x", "y"], "LF7 a warning is a sign every time it comes; the lines keep their pause, and what is no warning is no sign %s" % str(got))
	b.free()
	var only := ""
	var part := [0, 1]                             # (a share of the lords, for more than one run side by side)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("part="):
			part = [int(a.get_slice("=", 1).get_slice("/", 0)) - 1, int(a.get_slice("/", 1))]
		only = a.trim_prefix("only=") if a.begins_with("only=") else only
	var bad: Array = []
	var n := 0
	var i := -1
	for def: Dictionary in DbBossBook.data().bosses:
		i += 1
		if i % int(part[1]) != int(part[0]) or (def.get("kinds", []) as Array).is_empty() or (only != "" and String(def.id) != only):
			continue                                 # (the vault's warden has a hall and a test of his own)
		var why := await _falls(def)
		n += 1
		if why != "":
			bad.append("%s: %s" % [def.id, why])
	_ok(bad.is_empty() and n > 0, "LF2, LF3, LF5 %d lords fall, each as his row says: %s" % [n, bad])
	await _planted()
	print("test_db_lord_fall: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _words() -> void:
	var errs := DbBossBook.lint(DbBossBook.data(), DbBossBook.text())
	_ok(not errs.any(func(e: String) -> bool: return e.contains("fall")), "LF1 every lord has his fall and its words %s" % str(errs))
	var T: Dictionary = DbBossBook.text().duplicate(true)
	(T.bosses["rat_king"].fallen as Dictionary).erase("town")
	var D: Dictionary = DbBossBook.data().duplicate(true)
	for b: Dictionary in D.bosses:
		if String(b.id) == "den_mother":
			b.erase("fall")
	var e2 := DbBossBook.lint(D, T)
	_ok(e2.has("rat_king:text_no_fallen_town") and e2.has("den_mother:no_fall"), "LF1 planted: a lord without a fall, one without a word in the town: both named")
	var seen := {}
	var twice: Array = []
	for id: String in DbBossBook.text().bosses:
		for f: String in ["people", "town", "page"]:
			var t := String((DbBossBook.text().bosses[id].get("fallen", {}) as Dictionary).get(f, ""))
			if t != "" and seen.has(t):
				twice.append([id, f])
			seen[t] = true
			var filled := DbBossBook.line({tx = DbBossBook.text().bosses[id], name = "N", body = "b", place = "p", near = "q"}, "fallen/" + f)
			if filled.contains("{"):
				twice.append([id, f, "open token"])
	_ok(twice.is_empty(), "LF1 no two lords share a line, no token stays open %s" % str(twice))


func _strike(best: DungeonBestiary, rec: Dictionary, share: float) -> void:
	best._damage_occupant(rec, (rec.ai as MonsterAI).max_hp * share, "cut", 0, Vector3.FORWARD, 0, "melee")


func _tick(bl: DbBossLive, hero: RigActor, s: float, stop := Callable()) -> void:
	for _i in ceili(s / 0.05):
		bl.best.tick_combat(0.05, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}])
		if bl.best == null or not is_instance_valid(bl.best):
			return
		bl.step()
		hero.vitals.hp = hero.vitals.max_hp
		if stop.is_valid() and bool(stop.call()):
			return


## {vs, w, bl, hero, sid, plan}: the lord's level with his people out of the walls and a hero in the hall; {} when no plan holds him.
func _stage(def: Dictionary) -> Dictionary:
	var plan := {}
	for t: int in [3, 5, 2, 6]:
		plan = Duels.plan_for(def, t, _knobs)
		if not plan.is_empty():
			break
	if plan.is_empty():
		return {}
	plan.site_id = "fall_" + String(def.id)
	var vs := DelveBotRun.boot("")
	var w := DelveBotWorld.new()
	root.add_child(w)
	w.setup(vs)
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	vs.site_dungeon_roster.near_by_site_id = {plan.site_id: {settlement_id = TOWN, name = "Ashby"}}
	var lv := int(DbBossBook.boss_pack(plan).level)
	w.site_dungeons._pending[SLOT] = {lv: {level = lv, plan = plan, task = -1, out = [Duels.open_level(plan, lv)], slain = [], steps = null, ctx = {}, ready = false}}
	w.mount(SLOT, lv)
	var bl := w.site_dungeons.state(SLOT).get("boss", null) as DbBossLive
	var bot := DelveBot.new(w, String(plan.site_id), "steady", DelveBotRun.config(), {}, 7)      # (for his body)
	bot._spawn_hero()
	var hero := bot.hero
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	if bl != null and not bl.boss_rec().is_empty():
		hero.global_position = bl.best.cell_to_world(bl.boss_rec().cell) + Vector3(1.2, 0.0, 0.0)
	return {vs = vs, w = w, bl = bl, hero = hero, sid = String(plan.site_id), plan = plan, bot = bot}


func _end(g: Dictionary) -> void:
	(g.w as DelveBotWorld).release()
	(g.w as Node).queue_free()
	await process_frame


func _lights(bl: DbBossLive) -> Array:
	var vis: Node = bl.get_parent().get_node_or_null("DungeonVisuals") if bl.get_parent() != null else null
	return vis.find_children("*", "OmniLight3D", true, false).map(func(l: OmniLight3D) -> float: return l.light_energy) if vis != null else []


func _kill(bl: DbBossLive) -> void:
	for _i in 60:
		if not bool(bl.boss_rec().alive):
			break
		bl.fight.warded = false
		_strike(bl.best, bl.boss_rec(), 0.25)
	bl.step()


func _falls(def: Dictionary) -> String:
	var g := _stage(def)
	if g.is_empty() or g.bl == null or (g.bl as DbBossLive).boss_rec().is_empty():
		return "no hall"
	var bl: DbBossLive = g.bl
	var id := String(def.id)
	var out: Array[String] = []
	var alone: Array = []
	var after: Array = []
	bl.best.notice_alone.connect(func(t: String) -> void: alone.append(t))
	bl.best.notice.connect(func(t: String) -> void:
		if not alone.is_empty():
			after.append(t))
	var lit := _lights(bl)
	var his: Array = bl.add_ids.filter(func(x: String) -> bool: return bool(bl.best.find(x).get("alive", false)))
	_kill(bl)
	var how := String((def.fall as Dictionary).people)
	# LF2
	var slain := DbBossBook.line(bl.card, "slain")
	var people := DbBossBook.line(bl.card, "fallen/people")
	var ran := his.filter(func(x: String) -> bool: return bl.best.find(x).has("db_leaves")).size()
	var down := his.filter(func(x: String) -> bool: return not bool(bl.best.find(x).alive)).size()
	if alone.size() != 1 or not String(alone[0]).contains(slain):
		out.append("told %d times: %s" % [alone.size(), alone])
	elif (ran + down > 0) != String(alone[0]).contains(people):
		out.append("his people (%d) and what is said of them: %s" % [ran + down, alone[0]])
	if not after.any(func(t: String) -> bool: return t.contains("by hand")):
		out.append("not told what is left")
	# LF3, LF5
	if bl.fall != null and bl.fall._glow == null and String(def.fall.glow) != "":
		out.append("no glow")
	if bool(def.fall.dark) and not lit.is_empty() and _lights(bl) == lit:
		out.append("the lights do not sink")
	if how == "fall" and down != his.size():
		out.append("%d of his %d fell" % [down, his.size()])
	if how == "run" and ran != his.size():
		out.append("%d of his %d ran" % [ran, his.size()])
	var struck := [0]
	bl.best.enemy_attack_resolved.connect(func(_i: Dictionary) -> void: struck[0] += 1)
	_tick(bl, g.hero, 40.0, func() -> bool: return bl.fall == null)
	if bl.fall != null:
		out.append("not over in 40 s (%d run)" % bl.fall.runs.size())
	if struck[0] > 0:
		out.append("%d blows after his fall" % struck[0])
	if his.any(func(x: String) -> bool: return bool(bl.best.find(x).alive)):
		out.append("some of his are still there")
	if _lights(bl) != lit:
		out.append("the lights are not as they were")
	# LF6
	var vs: ValleySession = g.vs
	var page := SiteDungeonStory._cap(DbBossBook.line(bl.card, "fallen/page"))
	var h := SiteDungeonStory.hooks(g.plan, {settlement_id = TOWN, name = "Ashby"}, {})
	if String(h.deeds.boss_slain[1].args.body) != page or page == "":
		out.append("the page is not his own: %s" % h.deeds.boss_slain[1])
	if not vs.deed_history.any(func(d: Dictionary) -> bool: return String(d.get("site_id", "")) == g.sid and String(d.get("deed_kind", "")) in ["site_dungeon_boss_slain", "site_dungeon_boss_named_slain"] and String(d.text) != ""):
		out.append("no deed written down")
	var s: Dictionary = DbBossTalk.sites(vs)[0]
	var town := DbBossTalk.fallen(vs, s)
	var told := 0
	var elsewhere := 0
	for k in 12:
		told += int(String(DbBossTalk.tell(vs, 0, TOWN, "t%d" % k, false).get("kind", "")) == "fallen")
		elsewhere += int(String(DbBossTalk.tell(vs, 0, 99, "t%d" % k, false).get("kind", "")) == "fallen")
	if town == "" or told == 0 or (told == 12 and not bool(bl.card.region)) or elsewhere != 0:
		out.append("the town: \"%s\", asked 12 times told %d, elsewhere %d" % [town, told, elsewhere])
	var far := SiteAfterLive.news(vs, 0, "Elsewhere")
	var first := SiteAfterLive.news(vs, 0, "Ashby")
	var second := SiteAfterLive.news(vs, 0, "Ashby")
	if String(far.get("text", "")) == town or String(first.get("text", "")) != town or String(second.get("text", "")) == town:
		out.append("greeted: \"%s\", then \"%s\"" % [first.get("text", ""), second.get("text", "")])
	for d: Dictionary in vs.deed_history:                      # (no Chronicle runs here, so the deed is made older, not the day later)
		d.tick = int(d.tick) - (DbBossTalk.FALLEN_DAYS + 1) * DbBossEnd.TICKS_PER_DAY
	if DbBossTalk.fallen(vs, s) != "":
		out.append("still spoken of after a month")
	print("     %-16s %d fell, %d ran | %s" % [id, down, ran, alone[0] if not alone.is_empty() else ""])
	await _end(g)
	return "; ".join(PackedStringArray(out))


func _def(id: String) -> Dictionary:
	for b: Dictionary in DbBossBook.data().bosses:
		if String(b.id) == id:
			return b
	return {}


func _planted() -> void:
	# a lord with at least two who run
	var g := {}
	for id: String in ["bandit_captain", "goblin_warchief", "sapper_captain", "smuggler_queen"]:
		g = _stage(_def(id))
		if not g.is_empty() and (g.bl as DbBossLive).add_ids.size() >= 1:
			break
		if not g.is_empty():
			await _end(g)
	if g.is_empty():
		_ok(false, "LF4 nobody has people who run")
		return
	var bl: DbBossLive = g.bl
	var who := String(bl.card.id)
	_kill(bl)
	var one := String(bl.fall.runs.keys()[0]) if not bl.fall.runs.is_empty() else ""
	var a := bl.best.find(one)
	if not a.is_empty():
		_strike(bl.best, a, 0.05)
	_tick(bl, g.hero, 0.5)
	_ok(not a.is_empty() and bool(a.alive) and not a.has("db_leaves") and not (bl.fall != null and bl.fall.runs.has(one)), "LF4 %s: one who is struck as he runs turns round" % who)
	await _end(g)
	LordFall.planted = "stay"
	g = _stage(_def(who))
	bl = g.bl
	var his := bl.add_ids.duplicate()
	_kill(bl)
	_tick(bl, g.hero, 3.0)
	_ok(his.any(func(x: String) -> bool: return bool(bl.best.find(x).alive)), "LF3 planted: his people stay for a dead master, and that is seen")
	LordFall.planted = ""
	await _end(g)
