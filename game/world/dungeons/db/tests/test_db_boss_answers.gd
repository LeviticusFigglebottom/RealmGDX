extends SceneTree
## Combat, row 6: what each blow of each boss asks, and what each answer to it is worth. Where test_db_boss_duels shows
## that a reader wins the fight, this looks at every kind of blow by itself: each boss of bosses.json in its own room,
## each phase, each shape he strikes in there (the plain blow, the phase's signatures, the false stroke, a phase he
## darkens in the dark), met by a hero who has NOT learnt his weakness (the shortest tells there are) and who
##   stands, holds his guard, raises it at the last moment (a parry), dodges, walks back, or turns his face away.
## A parry and a dodge are tried at several moments before the blow lands. The hero stays on the spot when he dodges (the
## bot's body is held), so a dodge counts only for what its roll does, not for the way it goes.
##
## The table: per blow how long it is shown, what it costs one who stands (health; a gaze: wind), what a guard lets
## through and costs in wind, from when to when before the blow a parry and a dodge answer it, and `time`: how long he has
## seen it by the last moment at which the easiest of them still works (after a false stroke turns, from the turn).
##   BA1 every blow hurts one who stands             BA2 every blow can be dodged, a gaze turned from or held off
##   BA3 what is not shown as unguardable can be held and parried
##   BA4 in every phase of every boss each of the three answers something
##   BA5 a guard broken by an unguardable blow is up again before the next one lands
##   BA7 no blow is shown for less than TELL_S, none in the dark for less than TELL_DARK_S (the lead's word)
##   BA6 there is time to see it: at no blow does the last working moment come sooner than a man can move (REACT_S)
## Planted: BF1 the same boss with every blow unguardable is named by BA3 and BA4; BF2 one that shows nothing by BA6 and BA7.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_boss_answers.gd [-- --only=<boss id>,...] [--tier=N]

const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const DT := 1.0 / 60.0                    # the step the game runs at: a parry of four such steps is not to fall between two
const REACT_S := 0.25                    # a quick hand on a thing it waits for: nothing shorter can be answered by seeing it
const TELL_S := 0.51
const TELL_DARK_S := 0.55
const PARRY_AT: Array[float] = [0.03, 0.055, 0.08, 0.105, 0.13, 0.155, 0.18, 0.205, 0.255, 0.305]
const DODGE_AT: Array[float] = [0.03, 0.055, 0.08, 0.13, 0.18, 0.23, 0.28, 0.33, 0.43]
const HELD_S := 1.0e9

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(3000.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 3000 s")
		quit(2))
	_run.call_deferred()


func _arg(n: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return ""


## The shapes he strikes in in phase `i`: [{name, n (which wind-up it is), of (the shape a false one starts as), dark}].
static func shapes(def: Dictionary, i: int) -> Array:
	var out: Array = []
	var seen := {}
	var dark := ((def.phases[i] as Dictionary).get("room", []) as Array).has("dark")
	for false_one: bool in [false, true]:
		for n in range(1, 13):
			var f := DbBossFight.new(def)
			f.phase = i
			f.dark = dark and not false_one
			var of := String(((def.phases[i] as Dictionary).get("feint", {}) as Dictionary).get("of", ""))
			if false_one:
				if of == "":
					break
				f._earnest[of] = true
			var w := f.windup(n, 0.6, false)
			var turns := not (w.into as Dictionary).is_empty()
			if turns != false_one:
				continue
			var id := String(w.stroke) if String(w.stroke) != "" else (String(w.sig) if String(w.sig) != "" else "plain")
			var nm := id
			if turns:
				var into: Dictionary = w.into
				nm = "%s, turns to %s" % [id, String(into.stroke) if String(into.stroke) != "" else String(into.sig)]
			if not seen.has(nm):
				seen[nm] = true
				out.append({name = nm, n = n, of = of if turns else "", dark = f.dark})
	return out


static var carries := false      # does a dodge take him from the spot? (measure_dodge_carry)


## One blow of shape `sh` in phase `i`, met with `how` at `lead` seconds before it lands:
## {hit, tell, seen (since when it was shown as what it is), result, hp, wind (shares of the whole), free, next}.
static func meet(bot: Object, bl: DbBossLive, home: Vector3, spot: Vector3, i: int, sh: Dictionary, how: String, lead: float, plant := "") -> Dictionary:
	var hero: RigActor = bot.get("hero")
	var rec := bl.boss_rec()
	var ai: MonsterAI = rec.ai
	# both as they were: he whole, on his feet and free, the boss at home and about to strike
	hero.command(&"block", {"on": false, "dir": &""})
	for r: Dictionary in bl.best.occupants:                # (those he calls to him in a phase bite too: they wait)
		if String(r.id) != bl.boss_id:
			r.reel_t = HELD_S
			r.reel_kind = ""
			r.hold_t = 0.0
	rec.hold_t = 0.0
	rec.reel_t = HELD_S
	for _k in 160:
		hero.vitals.reset()
		hero.tick(DT)
		if hero.fsm.state == ActionFSM.State.IDLE and hero.fsm.hitstop <= 0.0:
			break
	hero.vitals.reset()
	hero.global_position = spot
	hero.velocity = Vector3.ZERO
	rec.cell = home
	rec.reel_t = 0.0
	rec.reel_kind = ""
	rec.poise = rec.max_poise
	rec.awake = true
	rec.lurk = false
	ai.hp = ai.max_hp
	ai.state = &"idle"
	ai.reactions = null                      # what he learnt of the last try is not carried into this one
	for ps: int in ai.debuffs_by_slot:       # nor the venom of a bite that landed in it
		(ai.debuffs_by_slot[ps] as Dictionary)["venom"] = 0
	bl.engaged = true
	if &"met" in bl:                      # (DB's boss who is not shot dead from a window: he has been met)
		bl.set(&"met", true)
	bl.hazards.clear()
	bl._room.clear()
	bl.fight.phase = i
	bl.fight.warded = false
	bl.fight.dark = bool(sh.dark)
	bl.fight.feints = true
	bl.fight._earnest = {} if String(sh.of) == "" else {String(sh.of): true}
	bl._cur = {}
	bl._gaze_off(rec)
	var spell := BossCaster.of(bl)           # one that also casts keeps it to himself: this table is of his blows
	if spell != null:
		spell.next_at = INF
		spell.ends_at = -1.0
	bl.swing_n = int(sh.n) - 1
	var blows: Array[Dictionary] = []
	var note := func(ev: Dictionary) -> void:
		if String(ev.get("attacker_id", "")) == bl.boss_id:
			blows.append(ev)
	bl.best.enemy_attack_resolved.connect(note)
	var got := {hit = false, tell = 0.0, seen = 0.0, result = "", hp = 0.0, wind = 0.0, free = 0.0, next = -1.0}
	var turned0 := bl.turned_n
	var began := -1.0
	var turned := -1.0
	var acted := false
	var hp0 := hero.vitals.hp
	var clock := 0.0
	while clock < 8.0 and blows.is_empty():
		clock += DT
		var winding := float(rec.hold_t) > 0.0 and began >= 0.0
		var to := bl.best.cell_to_world(rec.cell) - hero.global_position
		if not acted or how in ["guard", "parry"]:
			hero.face_yaw = atan2(to.x, to.z)
			hero.rotation.y = hero.face_yaw
		if winding:
			var left := float(rec.hold_t)
			match how:
				"guard", "parry":
					if not acted and left <= lead + 1e-4:
						acted = true
						hero.command(&"block", {"on": true, "dir": &""})
				"dodge":
					if not acted and left <= lead + 1e-4:
						acted = true
						hero.dodge(-Vector3(to.x, 0.0, to.z).normalized())
				"back":
					if clock - began >= REACT_S:
						acted = true
						bot.call(&"_step_straight", hero.global_position - Vector3(to.x, 0.0, to.z).normalized() * 3.0, float((bot.get("pace") as Dictionary).get("walk_mps", 2.6)) * DT)
				"turn":
					if left <= lead + 1e-4:
						acted = true
						hero.face_yaw = atan2(-to.x, -to.z)
						hero.rotation.y = hero.face_yaw
		if carries and hero.fsm.state == ActionFSM.State.DODGE:
			var go := hero._dodge_v * (1.0 - clampf(hero.fsm.state_t / 0.42, 0.0, 1.0)) * 1.6 * DT      # (as RigActor's own step)
			if bl.best._stand_at(bl.best.world_to_cell(hero.global_position + go)).x >= 0:
				hero.global_position += go
		bot.call(&"_tick", DT)
		if plant == "unguardable":
			rec["guard_break_blow"] = true
		elif plant == "unshown" and float(rec.hold_t) > 0.1:
			rec.hold_t = 0.1
			rec.windup_s = 0.1
		if began < 0.0 and float(rec.hold_t) > 0.0:
			began = clock
			got.tell = float(rec.hold_t)
		if turned < 0.0 and bl.turned_n > turned0:
			turned = clock
			got.seen = float(rec.hold_t)
	if turned < 0.0:
		got.seen = got.tell
	if not blows.is_empty():
		got.hit = true
		got.result = String(blows[0].get("result", ""))
		var low := hero.vitals.stamina
		for _k in 3:                             # (a gaze lands in the same breath as the blow that carries it)
			bot.call(&"_tick", DT)
			low = minf(low, hero.vitals.stamina)
		got.hp = (hp0 - hero.vitals.hp) / hero.vitals.max_hp
		got.wind = 1.0 - low / hero.vitals.max_stamina
		if got.result == "guard_break":
			blows.clear()
			var after := 3.0 * DT
			hero.command(&"block", {"on": false, "dir": &""})
			while after < 6.0 and blows.is_empty():
				after += DT
				if float(got.free) <= 0.0 and hero.fsm.state == ActionFSM.State.IDLE and not hero.vitals.is_winded():
					got.free = after
				bot.call(&"_tick", DT)
			got.next = after if not blows.is_empty() else INF
	bl.best.enemy_attack_resolved.disconnect(note)
	return got


## What every answer is worth against one shape: the row of the table.
static func row_of(bot: Object, bl: DbBossLive, home: Vector3, spot: Vector3, i: int, sh: Dictionary, plant := "") -> Dictionary:
	var gaze := String(sh.name) == "gaze"
	var r := {phase = i, name = String(sh.name) + (" (dark)" if bool(sh.dark) else ""), gaze = gaze, parry = [], dodge = []}
	var st := meet(bot, bl, home, spot, i, sh, "stand", 0.0, plant)
	r["hit"] = bool(st.hit)
	r["tell"] = float(st.tell)
	r["seen"] = float(st.seen)
	r["stand"] = [String(st.result), float(st.hp), float(st.wind)]
	r["unguardable"] = bool(bl.boss_rec().get("guard_break_blow", false))
	var g := meet(bot, bl, home, spot, i, sh, "guard", 0.45, plant)
	r["guard"] = [String(g.result), float(g.hp), float(g.wind)]
	r["free"] = float(g.free)
	r["next"] = float(g.next)
	var b := meet(bot, bl, home, spot, i, sh, "back", 0.0, plant)
	r["back"] = [String(b.result), float(b.hp), float(b.wind)]
	if gaze:
		var t := meet(bot, bl, home, spot, i, sh, "turn", 0.3, plant)
		r["turn"] = [String(t.result), float(t.hp), float(t.wind)]
		return r
	for lead: float in PARRY_AT:
		if String(meet(bot, bl, home, spot, i, sh, "parry", lead, plant).result) == "parried":
			(r.parry as Array).append(lead)
	for lead: float in DODGE_AT:
		var d := meet(bot, bl, home, spot, i, sh, "dodge", lead, plant)
		if bool(d.hit) and float(d.hp) <= 0.0:
			(r.dodge as Array).append(lead)
	return r


static func hurts(r: Dictionary) -> bool:
	return bool(r.hit) and (float(r.stand[1]) > 0.0 or (bool(r.gaze) and float(r.stand[2]) > 0.2))


static func dodged(r: Dictionary) -> bool:
	return (float(r.turn[1]) <= 0.0 and float(r.turn[2]) <= 0.01) if bool(r.gaze) else not (r.dodge as Array).is_empty()


static func held(r: Dictionary) -> bool:
	if bool(r.gaze):
		return float(r.guard[1]) <= 0.0
	return String(r.guard[0]) == "blocked" and float(r.guard[1]) < float(r.stand[1]) * 0.5


static func parried(r: Dictionary) -> bool:
	return not (r.parry as Array).is_empty()


## How long he has seen it by the last moment at which an answer of his still works.
static func time_of(r: Dictionary) -> float:
	var last := INF
	for a: Variant in (r.parry as Array) + (r.dodge as Array):
		last = minf(last, float(a))
	if bool(r.gaze) or not is_finite(last):
		last = 0.0
	return float(r.seen) - last


## What is wrong with the rows of one boss: {BA1: [...], ...} (empty lists: nothing).
static func judge(id: String, rows: Array) -> Dictionary:
	var bad := {BA1 = [], BA2 = [], BA3 = [], BA4 = [], BA5 = [], BA6 = [], BA7 = []}
	var by_phase := {}
	for r: Dictionary in rows:
		var at := "%s/%d %s" % [id, int(r.phase) + 1, String(r.name)]
		var p: Dictionary = by_phase.get_or_add(int(r.phase), {parry = false, dodge = false, guard = false})
		p.parry = p.parry or parried(r)
		p.dodge = p.dodge or dodged(r)
		p.guard = p.guard or held(r)
		if not hurts(r):
			(bad.BA1 as Array).append("%s: %s" % [at, str(r.stand)])
		if not dodged(r):
			(bad.BA2 as Array).append(at)
		if not bool(r.gaze) and String(r.shown_as) != "dodge" and not (held(r) and parried(r)):
			(bad.BA3 as Array).append("%s: guard %s, parry %s" % [at, str(r.guard), str(r.parry)])
		if String(r.guard[0]) == "guard_break" and not (float(r.free) > 0.0 and float(r.free) < float(r.next)):
			(bad.BA5 as Array).append("%s: free %.2f, next %.2f" % [at, float(r.free), float(r.next)])
		if time_of(r) < REACT_S:
			(bad.BA6 as Array).append("%s: %.2f s" % [at, time_of(r)])
	for r: Dictionary in rows:
		if float(r.tell) < (TELL_DARK_S if String(r.name).ends_with("(dark)") else TELL_S) - 0.026:      # (one step of the clock)
			(bad.BA7 as Array).append("%s/%d %s: %.2f s" % [id, int(r.phase) + 1, String(r.name), float(r.tell)])
	for i: int in by_phase:
		for a: String in ["parry", "dodge", "guard"]:
			if not bool(by_phase[i][a]):
				(bad.BA4 as Array).append("%s/%d: no %s" % [id, i + 1, a])
	return bad


static func _span(a: Array) -> String:
	return "none" if a.is_empty() else "%.2f to %.2f" % [float(a.max()), float(a.min())]


static func _pc(a: Array) -> String:
	return "%s, %d%% health, %d%% wind" % [String(a[0]), roundi(100.0 * float(a[1])), roundi(100.0 * float(a[2]))]


static func line_of(id: String, r: Dictionary) -> String:
	return "| %s | %d | %s | %.2f | %s | %s | %s | %s | %s | %s | %.2f |" % [id, int(r.phase) + 1, String(r.name), float(r.seen), _pc(r.stand), _pc(r.guard),
		"no" if bool(r.gaze) else _span(r.parry), _pc(r.turn) + " (turned)" if bool(r.gaze) else _span(r.dodge), _pc(r.back),
		"%.2f / %.2f" % [float(r.free), float(r.next)] if String(r.guard[0]) == "guard_break" else "-", time_of(r)]


## His rows, all of them or (for a plant) the first phase's only.
static func rows_of(bot: Object, bl: DbBossLive, plant := "") -> Array:
	var out: Array = []
	var def: Dictionary = bl.card.def
	var home := Vector3(bl.boss_rec().cell)
	var spot := (bot.get("hero") as RigActor).global_position
	for i in ((def.phases as Array).size() if plant == "" else 1):
		for sh: Dictionary in shapes(def, i):
			var r := row_of(bot, bl, home, spot, i, sh, plant)
			# what the table of the bosses says he is shown: the last shape of a false stroke
			var id := String(sh.name).get_slice(", turns to ", 1) if String(sh.of) != "" else String(sh.name)
			r["shown_as"] = "" if id == "plain" else String(bl.fight.shape(id).read)
			out.append(r)
	return out


## He stands before the boss, everybody else of the place held: [bot, live] ([] when it cannot be).
static func set_up(world: DelveBotWorld, plan: Dictionary, prep: Dictionary, cfg: Dictionary) -> Array:
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = Duels.SLOT}])
	var bot := DelveBot.new(world, String(plan.site_id), "steady", cfg, {}, 7)
	bot._spawn_hero()
	var lv := int(DbBossBook.boss_pack(plan).get("level", 0))
	world.site_dungeons._pending[Duels.SLOT] = {lv: {level = lv, plan = plan, task = -1, out = [prep], slain = [], steps = null, ctx = {}, ready = false}}
	if world.mount(Duels.SLOT, lv) == null:
		bot._teardown()
		return []
	bot.level = lv
	bot.doors_open = true
	bot.mem[lv] = {visited = {}, peeked = {}, used = {}, searched = {}, spotted = {}, read = {}, dead_ends = {}}
	var bl := bot.boss_live()
	if bl == null or bl.boss_rec().is_empty():
		bot._teardown()
		return []
	for r: Dictionary in bl.best.occupants:
		if String(r.id) != bl.boss_id:
			r.reel_t = HELD_S
			r.reel_kind = ""
	bot.hero.global_position = bl._centre_world()
	bot._dirty = true
	bot._refresh()
	var rec := bl.boss_rec()
	var foe := bl.best.cell_to_world(rec.cell)
	var want := float(rec.reach_m) * 0.6 + bl.best._girth(rec, foe + Vector3.BACK) + DungeonBestiary.PLAYER_RADIUS_M
	var at := Vector3.INF
	for k: Vector3i in bot._room_cells.get(String(bl.card.room), []):
		var w := bot._world_of(bot._nodes[k])
		if absf(w.y - foe.y) < 0.6 and not bl.best.wall_between(bl.best.world_to_cell(w), bl.best.world_to_cell(foe)) \
				and (not at.is_finite() or absf(w.distance_to(foe) - want) < absf(at.distance_to(foe) - want)):
			at = w
	if not at.is_finite():
		bot._teardown()
		return []
	bot.hero.global_position = at
	return [bot, bl]


func _run() -> void:
	print("== test_db_boss_answers ==")
	var cfg := DelveBotRun.config()
	var D: Dictionary = cfg.get("duels", {})
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	root.add_child(world)
	world.setup(vs)
	var knobs := DungeonRoster.resolve_knobs({})
	var only := _arg("only").split(",", false)
	var tier := int(_arg("tier"))
	var bad := {BA1 = [], BA2 = [], BA3 = [], BA4 = [], BA5 = [], BA6 = [], BA7 = []}
	var none: Array = []
	var bosses := 0
	var blows := 0
	var plants: Array[Dictionary] = []
	print("| boss | phase | blow | shown s | stands | guards | parry, s before | dodge, s before | walks back | broken guard: free / next blow s | time s |\n|---|---|---|---|---|---|---|---|---|---|---|")
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		if (not only.is_empty() and not only.has(String(def.id))) or String(def.get("host", "")) != "":
			continue                                  # (the vault's warden fights in his host's own place)
		var t0 := Time.get_ticks_msec()
		var p := Duels.plan_for(def, tier if tier > 0 else int((D.get("tiers", {}) as Dictionary).get(String(def.id), D.get("tier", 2))), knobs)
		var got: Array = [] if p.is_empty() else set_up(world, p, Duels.open_level(p, int(DbBossBook.boss_pack(p).get("level", 0))), cfg)
		if got.is_empty():
			none.append(String(def.id))
			continue
		var bot: DelveBot = got[0]
		var bl: DbBossLive = got[1]
		var rows := rows_of(bot, bl)
		for r: Dictionary in rows:
			print(line_of(String(def.id), r))
		var b := judge(String(def.id), rows)
		for k: String in b:
			(bad[k] as Array).append_array(b[k])
		bosses += 1
		blows += rows.size()
		if plants.is_empty():
			for pl: String in ["unguardable", "unshown"]:
				plants.append(judge(String(def.id), rows_of(bot, bl, pl)))
		print("  %s: a %s, %s in the hero's hand, %d kinds of blow, %d ms" % [String(def.id), String(bl.boss_rec().species), bot._arch(), rows.size(), Time.get_ticks_msec() - t0])
		bot._teardown()
	_ok(none.is_empty() and bosses > 0, "BA0 every boss could be stood before (%d bosses, %d kinds of blow)" % [bosses, blows], str(none))
	_ok((bad.BA1 as Array).is_empty(), "BA1 every blow hurts one who stands", str(bad.BA1))
	_ok((bad.BA2 as Array).is_empty(), "BA2 every blow can be dodged, a gaze turned from", str(bad.BA2))
	_ok((bad.BA3 as Array).is_empty(), "BA3 what is not shown as unguardable can be held and parried", str(bad.BA3))
	_ok((bad.BA4 as Array).is_empty(), "BA4 in every phase a parry, a dodge and a guard each answer something", str(bad.BA4))
	_ok((bad.BA5 as Array).is_empty(), "BA5 a broken guard is up again before the next blow lands", str(bad.BA5))
	_ok((bad.BA6 as Array).is_empty(), "BA6 every blow is seen %.2f s before the last moment to answer it" % REACT_S, str(bad.BA6))
	print("  BA7 (a measure, asked of the Vault Warden only) shown for less than %.2f s: %s" % [TELL_S, bad.BA7])
	if plants.size() == 2:
		_ok(not (plants[0].BA3 as Array).is_empty() and not (plants[0].BA4 as Array).is_empty(), "BF1 planted: a boss no guard and no parry holds is named", str(plants[0].BA4))
		_ok(not (plants[1].BA6 as Array).is_empty() and not (plants[1].BA7 as Array).is_empty(), "BF2 planted: a boss who shows nothing is named", str(plants[1].BA6))
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
