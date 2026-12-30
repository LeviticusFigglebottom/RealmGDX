extends SceneTree
## Cloud DB: the smugglers' queen as an event (docs/cloud/db/LORDS_THREE.md, LordSluice).
##   QU1 the hall stands by the rules; she sits and speaks and fights nobody who keeps his distance; the bargain is open meanwhile
##   QU2 the glass runs through: water to the knee, and she wades slower; again: over his head; it is there for whoever swims
##   QU3 the wheel holds it for one turn of the glass, and no longer
##   QU4 her chain takes him on the floor and goes under him on a quay
##   QU5 her hook: who stays is pulled in; who has gone from there leaves it in the wood, and her open
##   QU11 who only walks aside, a third of a second after her sign, is not where the hook comes down; who starts too late is
##   QU6 in the last water she stands on quays, never on his, and goes from one to another; who takes her hand has spared her
##   QU7 when it is over the water falls; a load in the middle finds the water of that phase coming
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_sluice.gd

const SLOT := 1
const S := 0.0625

var fails := 0
var passes := 0
var vs: ValleySession
var world: DelveBotWorld
var plan: Dictionary
var hero: RigActor


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	LordEvent.planted_cut_short = true       # (these rows bring him to a part, or to his end, by one blow; that a part does not end so is LE18's)
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


## A hall wide enough for her quays (a lair's: a generated cove's is 13 m across), and she in it.
static func sluice_place(id: String, seed_v := 6100, tier := 2) -> Dictionary:
	for s in 14:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = id, seed = seed_v + 131 * s, kind = "lair", tier = tier}), DungeonRoster.resolve_knobs({}))
		var pk := DbBossBook.boss_pack(p)
		if pk.is_empty():
			continue
		var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
		var d: Vector3i = (r.hi as Vector3i) - (r.lo as Vector3i)
		if mini(d.x, d.z) < 300:
			continue
		p.kind = "smugglers_cove"
		p.faction = "smugglers"
		pk["species"] = "smugglers"
		(p.occupants as Dictionary).packs = [pk]
		pk["escort"] = [0, 0]
		p.mission.boss["lord"] = {pieces = LordPieces.quays(r)}
		if String(DbBossBook.pick(p).get("id", "")) == "smuggler_queen" and LordPieces.violations(p).is_empty():
			p.digest = SiteDungeonPlanner.digest(p)
			return p
	return {}


func _run() -> void:
	plan = sluice_place("qu")
	_ok(not plan.is_empty() and (DbBossBook.card(plan).def as Dictionary).has("event"), "QU1 a hall with its quays, and the fight that goes with them")
	if not plan.is_empty():
		vs = DelveBotRun.boot("")
		world = DelveBotWorld.new()
		root.add_child(world)
		world.setup(vs)
		_hall()
		world.release()
		root.remove_child(world)
		world.free()
		vs.release()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _mount(fresh := true) -> DbBossLive:
	if fresh:
		plan.site_id = "qu_%d" % (passes + fails)
	world.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	world.site_dungeons.unmount(SLOT)
	if world.mount(SLOT, int(plan.mission.boss.level)) == null:
		return null
	if hero == null:
		var bot := DelveBot.new(world, String(plan.site_id), "steady", DelveBotRun.config(), {}, 7)
		bot._spawn_hero()
		hero = bot.hero
	hero.vitals.hp = hero.vitals.max_hp
	return world.site_dungeons.state(SLOT).get("boss") as DbBossLive


func _tick(bl: DbBossLive, secs: float, each := Callable()) -> void:
	for i in int(secs * 30.0):
		bl.best.tick_combat(1.0 / 30.0, [{slot = 0, actor = hero, untouchable = false, gait = "walk"}])
		bl.step()
		if each.is_valid() and bool(each.call()):
			return


func _put(bl: DbBossLive, c: Vector3) -> void:
	hero.global_position = bl.best.cell_to_world(c)


func _on_quay(bl: DbBossLive, id: String) -> Vector3:
	var m := bl.event._middle(id)
	return Vector3(m.x, bl.event.pieces._floor + 16.0, m.z)


## In the fight, he far off, her hands down.
func _on() -> DbBossLive:
	var bl := _mount()
	bl.engaged = true
	bl.event._free()
	(bl.event as LordSluice)._hook_at = 1.0e9
	_put(bl, _on_quay(bl, "q0"))
	bl.boss_rec().awake = true
	return bl


func _hall() -> void:
	var bl := _mount()
	if bl == null or not bl.event is LordSluice:
		_ok(false, "QU1 her hall stands")
		return
	var ev := bl.event as LordSluice
	var rec := bl.boss_rec()
	var mid := bl.best.world_to_cell(bl._centre_world())
	var off := ((mid - (rec.cell as Vector3)) * Vector3(1, 0, 1)).normalized()
	off = off if off.length() > 0.5 else Vector3(1, 0, 0)
	var stand := bl.best.paths.roomy((rec.cell as Vector3) + off * 96.0)
	_put(bl, stand)
	_tick(bl, 20.0)
	var sat := not bl.engaged and hero.vitals.hp == hero.vitals.max_hp and bl.lines.any(func(l: String) -> bool: return l.contains("not the watch"))
	var deal := bl.use_points().has("end:take_a_cut") and not bl.use_points().has("wheel")
	hero.global_position = bl.best.cell_to_world((rec.cell as Vector3) + off * 40.0)
	_tick(bl, 3.0)
	_ok(sat and deal and bl.engaged, "QU1 she sits and speaks and leaves him alone; near her she rises", "sat %s, bargain %s, then %s; %.1f m off" % [sat, deal, bl.engaged, stand.distance_to(rec.cell) * S])
	# QU2
	bl = _on()
	ev = bl.event as LordSluice
	rec = bl.boss_rec()
	var wf: Variant = world.site_dungeons.state(SLOT).get("water_field")
	_tick(bl, 1.0)
	wf = world.site_dungeons.state(SLOT).get("water_field")
	var here := (Vector3(mid.x, ev.pieces._floor + 1.0, mid.z) + ev.pieces._off) * S
	var dry := float((wf as RefCounted).call(&"query_world_y", here))
	ev.glass_at = bl.best.sim_time + 0.5
	_tick(bl, 6.0)
	var knee := float((wf as RefCounted).call(&"query_world_y", here)) - ev.tide.lo.y
	var slow := float(rec.pace) / ev._pace
	var p1 := bl.fight.phase
	ev.glass_at = bl.best.sim_time + 0.5
	_tick(bl, 12.0)
	var deep := float((wf as RefCounted).call(&"query_world_y", here)) - ev.tide.lo.y
	_ok(dry == -INF and p1 == 1 and absf(knee - 0.45) < 0.02 and absf(slow - 0.7) < 0.01 and bl.fight.phase == 2 and absf(deep - 1.6) < 0.02, "QU2 dry, to the knee, over his head, by the glass", "%.2f and %.2f m; she goes at %.2f of her pace; phases %d, %d" % [knee, deep, slow, p1, bl.fight.phase])
	# QU3
	bl = _on()
	ev = bl.event as LordSluice
	_tick(bl, 0.2)
	var had := bl.use_points().has("wheel")
	var said := bl.use("wheel", 0)
	ev.glass_at = bl.best.sim_time + 0.3
	_tick(bl, 2.0)
	var held := bl.fight.phase == 0 and ev.tide.y == 0.0
	ev.glass_at = bl.best.sim_time + 0.3
	_tick(bl, 2.0)
	_ok(had and bool(said.ok) and String(said.text) != "" and held and bl.fight.phase == 1, "QU3 the wheel holds it for one turn, and no longer", "%s; then phase %d" % [said.text, bl.fight.phase])
	# QU4
	bl = _on()
	ev = bl.event as LordSluice
	rec = bl.boss_rec()
	var lost: Array = []
	for up: bool in [false, true]:
		var q := _on_quay(bl, "q1")
		var beside := bl.best.paths.roomy(Vector3(q.x - 28.0, ev.pieces._floor, q.z))
		rec.cell = beside
		rec["db_seated"] = true
		rec.reel_t = 0.0
		_put(bl, Vector3(q.x - 12.0, q.y, q.z) if up else beside + Vector3(0, 0, 18.0))
		hero.vitals.hp = hero.vitals.max_hp
		ev._begin_own(rec, "chain", bl.best.sim_time)
		_tick(bl, 2.5, func() -> bool: return ev._own == "")
		lost.append(hero.vitals.max_hp - hero.vitals.hp)
	_ok(lost[0] > 3.0 and lost[1] == 0.0, "QU4 the chain takes him on the floor and goes under him on a quay", str(lost))
	# QU5
	for stay: bool in [true, false]:
		bl = _on()
		ev = bl.event as LordSluice
		rec = bl.boss_rec()
		var q := _on_quay(bl, "q1")
		rec.cell = bl.best.paths.roomy(Vector3(q.x - 84.0, ev.pieces._floor, q.z))
		_put(bl, q)
		hero.vitals.hp = hero.vitals.max_hp
		ev._throw(rec, {actor = hero, slot = 0}, bl.best.sim_time)
		var sign_s := float(rec.hold_t)
		if not stay:
			_tick(bl, sign_s - 0.3)
			_put(bl, q + Vector3(0, 0, 24))
		_tick(bl, 3.0, func() -> bool: return ev._own == "")
		var c := bl.best.world_to_cell(hero.global_position)
		if stay:
			_ok(sign_s >= 0.6 and hero.vitals.hp < hero.vitals.max_hp and c.y < q.y - 8.0 and LordPieces._gap(LordPieces._box(ev.pieces.specs.q1), c) > 4.0, "QU5 who stays is pulled in", "sign %.2f s, %.0f health, %.1f m lower" % [sign_s, hero.vitals.max_hp - hero.vitals.hp, (q.y - c.y) * S])
		else:
			_ok(hero.vitals.hp == hero.vitals.max_hp and float(rec.reel_t) > 2.0, "QU5 who has gone from there leaves it in the wood", "she hangs on to it %.1f s" % float(rec.reel_t))
	# QU11: the hook flies to where he stood when she threw. He walks, he does not run; a third of a second goes by before he starts
	for late: bool in [false, true]:
		bl = _on()
		ev = bl.event as LordSluice
		rec = bl.boss_rec()
		var q2 := _on_quay(bl, "q1")
		rec.cell = bl.best.paths.roomy(Vector3(q2.x - 84.0, ev.pieces._floor, q2.z))
		_put(bl, q2)
		hero.vitals.hp = hero.vitals.max_hp
		ev._throw(rec, {actor = hero, slot = 0}, bl.best.sim_time)
		var lasts := float(rec.hold_t)
		var from_s := lasts - 0.2 if late else 0.35
		var gone := [0.0, 0.0]                       # s since the sign, m he has gone
		_tick(bl, 3.0, func() -> bool:
			gone[0] += 1.0 / 30.0
			if ev._own != "" and gone[0] > from_s and gone[1] < 1.4:
				gone[1] += RigActor.WALK / 30.0
				_put(bl, q2 + Vector3(0, 0, gone[1] / S))
			return ev._own == "")
		var hurt := hero.vitals.max_hp - hero.vitals.hp
		_ok((hurt > 0.0) == late, "QU11 %s" % ("planted: who starts a fifth of a second before it comes down is caught" if late else "a walk aside, begun a third of a second after her sign, saves him"), "sign %.2f s, %.2f m aside, %.0f health" % [lasts, gone[1], hurt])
	# QU6
	bl = _on()
	ev = bl.event as LordSluice
	rec = bl.boss_rec()
	bl._phases(bl.fight.on_hp(0.3), 0)
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp * 0.3
	rec.reel_t = 0.0
	_put(bl, _on_quay(bl, "q2"))
	var stood := {}
	var bad := 0
	var on_rope := Vector3.INF
	var leap := 0.0
	var swung := false
	for i in 900:
		hero.vitals.hp = hero.vitals.max_hp
		if hero.global_position.y < bl.best.cell_to_world(_on_quay(bl, "q2")).y - 0.3:
			_put(bl, _on_quay(bl, "q2"))
		_tick(bl, 0.034)
		if not ev._rope.is_empty():
			var c0 := rec.cell as Vector3
			if on_rope.is_finite():
				leap = maxf(leap, c0.distance_to(on_rope) * S)
			on_rope = c0
			swung = swung or LordEvent.clip_of(rec) == "swings_over"
			continue
		on_rope = Vector3.INF
		if ev._perch != "":
			stood[ev._perch] = true
			bad += int(ev._perch == "q2" or (rec.cell as Vector3).y < ev.pieces._floor + 15.0)
	_ok(swung and leap > 0.0 and leap < 1.2, "QU6 she goes over on the rope: nowhere does she jump", "at most %.2f m in a thirtieth of a second" % leap)
	var early := bl.use_points().has("end:take_her_hand") or bool(bl.use("end:take_her_hand", 0).ok)
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp * 0.14
	_tick(bl, 4.0, func() -> bool: return LordEvent.clip_of(rec) == "hangs")
	_tick(bl, 3.0)
	var hung := LordEvent.clip_of(rec) == "hangs" and (rec.cell as Vector3).y < ev.pieces._floor + 15.0 and float(rec.hold_t) <= 0.0
	var let_be := LordEvent.clip_of(rec)
	_tick(bl, 12.0, func() -> bool: return LordEvent.clip_of(rec) != "hangs")
	_ok(not early and hung and LordEvent.clip_of(rec) != "hangs" and not bl.use_points().has("end:take_her_hand") and not bl.finished, "QU6 near her end she hangs by its edge: only then is there a hand to take; and nobody takes it, she has herself up again", "early %s, %s" % [early, let_be])
	# QU8: the edge is a metre over her feet, whatever the water does; up comes a clip, and she stands on the quay when it is over, not before
	var clips: Array = []
	var edge: Array = []
	ev._hung = -1.0
	_tick(bl, 6.0, func() -> bool: return LordEvent.clip_of(rec) == "hangs")
	edge.append((ev._quay_top(ev._perch) - (rec.cell as Vector3).y) * S)
	var hangs_at := rec.cell as Vector3
	ev._hung = bl.best.sim_time + 0.2
	var stays := true
	_tick(bl, 1.5, func() -> bool:
		if clips.is_empty() or clips[-1] != LordEvent.clip_of(rec):
			clips.append(LordEvent.clip_of(rec))
		if LordEvent.clip_of(rec) == "pulled_up":
			stays = stays and (rec.cell as Vector3).distance_to(hangs_at) < 0.1
		return false)
	_tick(bl, 1.0, func() -> bool: return LordEvent.clip_of(rec) != "pulled_up")
	var up: Vector3 = ev._rope.get("from", rec.cell)          # (from there she goes over to another at once)
	_ok(absf(float(edge[0]) - PersonActs.EDGE_H) < 0.02 and clips == ["hangs", "pulled_up"] and stays and absf(up.y - ev._quay_top(ev._perch)) < 0.1 and ((up - hangs_at) * Vector3(1, 0, 1)).length() * S > 0.4,
		"QU8 she hangs a metre under the edge, is drawn up over it, and then stands on the quay", "edge %.2f m over her feet, %s, %.2f m in" % [edge[0], clips, ((up - hangs_at) * Vector3(1, 0, 1)).length() * S])
	# QU9: how far off her hook has caught, and how high the rope of her swing hangs from
	ev._hooked = {slot = 0, at = (rec.cell as Vector3) + Vector3(80.0, 8.0, 0.0)}
	var l := ev.line_of(rec)
	ev._hooked = {}
	_ok(absf(float(l[0]) - 5.0) < 0.05 and absf(float(l[1]) - 0.5) < 0.05 and float(l[2]) > 2.3 and float(l[2]) < 14.0, "QU9 her line goes to where the hook has caught, and up to the roof over her", str(l))
	ev._hung = -1.0
	_tick(bl, 6.0, func() -> bool: return LordEvent.clip_of(rec) == "hangs")
	var hand := bl.use_points().has("end:take_her_hand")
	var out := bl.use("end:take_her_hand", 0)
	_ok(stood.size() >= 2 and bad == 0 and hand and bool(out.ok) and bl.finished, "QU6 from quay to quay, never his; and her hand can be taken", "%s, %d times on his or in the water; %s" % [stood.keys(), bad, out.text])
	_tick(bl, 5.0)
	_ok(ev.tide.y < 0.05, "QU6 and the water falls behind her as well", "%.2f m" % ev.tide.y)
	# QU10: slain by the edge she lets go of it, and does not turn up beside the quay first
	bl = _on()
	ev = bl.event as LordSluice
	rec = bl.boss_rec()
	bl._phases(bl.fight.on_hp(0.2), 0)
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp * 0.14
	_tick(bl, 14.0, func() -> bool: return LordEvent.clip_of(rec) == "hangs")
	var where := rec.cell as Vector3
	bl.best._damage_occupant(rec, 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
	_ok(not bool(rec.alive) and LordEvent.clip_of(rec) == "lets_go" and (rec.cell as Vector3).distance_to(where) < 0.1, "QU10 slain as she hangs she lets go of the edge where she is", LordEvent.clip_of(rec))
	# QU7
	bl = _on()
	ev = bl.event as LordSluice
	rec = bl.boss_rec()
	bl._phases(bl.fight.on_hp(0.5), 0)
	(rec.ai as MonsterAI).hp = (rec.ai as MonsterAI).max_hp * 0.5
	_tick(bl, 5.0)
	ev.write()
	bl = _mount(false)
	ev = bl.event as LordSluice
	_put(bl, _on_quay(bl, "q0"))
	_tick(bl, 5.0)
	var came := ev.tide.y
	bl.best._damage_occupant(bl.boss_rec(), 1.0e6, "cut", 0, Vector3.FORWARD, 0, "melee")
	_tick(bl, 3.0)
	_ok(bl.fight.phase == 1 and absf(came - 0.45) < 0.02 and bl.finished and ev.tide.y < 0.02, "QU7 a load finds the water of that phase; when she is dead it falls", "%.2f m, then %.2f" % [came, ev.tide.y])
