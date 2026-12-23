extends SceneTree
## The moment of a kind (SiteMoments builds it, SiteStage plays it): the three that are whole: the passage that comes down
## behind him, the dead crew, the tide. Real session, real levels, the real key road; no scene, no pictures.
##   MO1 moments.json: every row has a stage that exists, its words, and sounds the game has
##   MO2 generated levels of every size: the piece stands in its room and the level still passes its walk; one without
##       room for it has none (and says its line as before). How many of each is printed
##   MO3 the passage: he comes in, it warns, then the way behind him is full of stones: nobody passes, his hands are never
##       held; while he, or a body, stands in it, it does not fall
##   MO4 it cannot shut him in: from either side four pulls open it, also for a second player, and it stays open
##   MO5 the crew: they lie until he comes, then rise one after another beside the ship; when all are down they stay so
##   MO6 the tide: the water rises in the field he wades and swims in, the hull with it, and stays
##   MO7 saved in the middle and loaded into a new session: the heap lies there and can be cleared, the crew is up, the
##       water stands; a save without a moment has no row and is the same to the byte
##   MO8 begun by another player, it happens here too, once
## Planted (`-- --plant=<name>`): `harsh` (it falls on whoever stands there) MO3 red; `forget` (the save loses the row) MO7
## red; `walled` (the pulls do nothing) MO4 red.
## godot --headless --path game --script res://world/dungeons/tests/test_site_moments.gd [-- --only=mine] [--seeds=N]

const SLOT := 1
const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const KINDS := ["mine", "barrow", "smugglers_cove"]


## What SiteStage asks of the living valley.
class Valley extends Node3D:
	var player_actor: RigActor = null
	var player_ctrl: Object = null
	var local_slot := 0
	var hud: Object = null
	var sound_bank: SoundBank = null


var _passed := 0
var _failed := 0
var _plant := ""
var _only := ""
var _seeds := 2
var _plans: Dictionary = {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plant="):
			_plant = a.substr(8)
		elif a.begins_with("--only="):
			_only = a.substr(7)
		elif a.begins_with("--seeds="):
			_seeds = int(a.substr(8))
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String) -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", gid, what])


func _run() -> void:
	_table()
	_levels()
	for kind: String in KINDS:
		if (_only == "" or _only == kind) and _plans.has(kind):
			match kind:
				"mine": await _mine(_plans[kind])
				"barrow": await _crew(_plans[kind])
				"smugglers_cove": await _tide(_plans[kind])
	print("SUMMARY test_site_moments: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _table() -> void:
	var known := {}
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://audio/sounds.json"))
	for snd: Variant in ((doc as Dictionary).get("sounds", []) as Array):
		known[String((snd as Dictionary).get("name", ""))] = true
	var bad: Array[String] = []
	var kinds: Dictionary = SiteMoments.table().get("kinds", {})
	for k: String in kinds:
		var r: Dictionary = kinds[k]
		if not String(r.get("stage", "")) in ["collapse", "crew", "tide"] or String(r.get("line", "")) == "" or String(r.get("after", "")) == "":
			bad.append(k)
		for when: String in r.get("sounds", {}):
			if not known.has(String((r.sounds[when] as Array)[0])):
				bad.append("%s: no sound %s" % [k, (r.sounds[when] as Array)[0]])
	_ok("MO1", kinds.size() >= 3 and bad.is_empty(), "%d kinds with a stage %s" % [kinds.size(), str(bad)])


func _plan(kind: String, size: String, s: int) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "moment_%s_%s_%d" % [kind, size, s], seed = 7000 + s * 131, kind = kind, tier = 3 if size == "delve" else 1, size = size})
	rec["size"] = size
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


func _levels() -> void:
	for kind: String in KINDS:
		if _only != "" and _only != kind:
			continue
		var n := 0
		var staged := 0
		var bad: Array[String] = []
		var bare: Array[String] = []
		for size: String in ["den", "hold", "delve"]:
			for s in _seeds:
				var p := _plan(kind, size, s)
				var mo: Dictionary = (p.mission as Dictionary).get("moment", {})
				if mo.is_empty():
					continue
				n += 1
				var plain := SiteDungeonBuilder.build_level(p, int(mo.level))
				var was := SiteDungeonWalk.lint(plain, p, int(mo.level), {})
				var b := SiteDungeonBuilder.build_level(p, int(mo.level))
				var m := SiteMoments.lay(b, p, int(mo.level), [])
				var now := SiteDungeonWalk.lint(b, p, int(mo.level), {})
				if m.is_empty():
					var rm: Dictionary = (b.rooms as Dictionary).get(String(mo.room), {})
					bare.append("%s %d (%s %s)" % [size, s, rm.get("shape", ""), str((rm.hi as Vector3i) - (rm.lo as Vector3i)) if rm.has("hi") else ""])
				else:
					staged += 1
					if not _plans.has(kind) or size == "hold" and s == 0:
						_plans[kind] = p
				for v: Variant in now.violations:
					if not (was.violations as Array).has(v) and not String(v).begins_with("HEADROOM_LOW"):
						bad.append("%s %d: %s" % [size, s, v])
		_ok("MO2", staged > 0 and staged * 2 >= n and bad.is_empty(), "%s: staged in %d of %d levels, new faults of the walk %s, no room in %s" % [kind, staged, n, str(bad), str(bare)])


# ------------------------------------------------------------------ a small world

func _place(vs: ValleySession, plan: Dictionary) -> Dictionary:
	var v := Valley.new()
	root.add_child(v)
	var w := DelveBotWorld.new()
	v.add_child(w)
	w.setup(vs)
	w.set_sites([{site_id = plan.site_id, plan = plan, slot = SLOT}])
	w.mount(SLOT, int((plan.mission.moment as Dictionary).level))
	var hero := Rig.hero(v, 0, 9001)
	v.player_actor = hero
	hero.set_physics_process(false)
	return {v = v, w = w, sd = w.site_dungeons, stage = w.site_dungeons.state(SLOT).get("stage", null), hero = hero, plan = plan, vs = vs}


func _end(x: Dictionary) -> void:
	(x.w as DelveBotWorld).release()
	(x.v as Node).queue_free()
	for _i in 3:
		await process_frame


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## Runs until the stage says `what` (true) or `secs` are over.
func _until(st: SiteStage, what: String, secs: float) -> bool:
	var got := [false]
	var f := func(h: String) -> void: got[0] = bool(got[0]) or h == what
	st.happened.connect(f)
	var n := int(secs * Engine.physics_ticks_per_second)
	while not bool(got[0]) and n > 0:
		n -= 1
		await physics_frame
	st.happened.disconnect(f)
	return bool(got[0])


## A stand cell the walk reaches in the moment's room, nearest to `want_m` from `p`.
func _stand(x: Dictionary, p: Vector3, want_m: float, clear_of: Array = []) -> Vector3:
	var st: Dictionary = (x.sd as ValleySiteDungeons).state(SLOT)
	var reach: Dictionary = SiteDungeonWalk.lint(st.built, x.plan, int(st.level), {keep_reach = true}).get("reach", {}) if not x.has("reach") else x.reach
	x["reach"] = reach
	var got := Vector3.INF
	var err := INF
	for c: Vector3i in reach:
		if posmod(c.x, 2) != 0 or posmod(c.z, 2) != 0:
			continue
		var w := (x.sd as ValleySiteDungeons)._stand_world(SLOT, c)
		if (x.sd as ValleySiteDungeons).room_at(SLOT, w + Vector3(0.0, 0.1, 0.0)) != String((st.built.moment as Dictionary).room) or absf(w.y - p.y) > 1.5:
			continue
		if clear_of.any(func(q: Vector3) -> bool: return q.distance_to(w) < 3.0):
			continue
		var e := absf(Vector2(w.x - p.x, w.z - p.z).length() - want_m)
		if e < err:
			err = e
			got = w
	return got


## Can one walk through way `n` now?
func _passes(x: Dictionary) -> bool:
	var st: Dictionary = (x.sd as ValleySiteDungeons).state(SLOT)
	var w: Dictionary = (st.built.moment.ways as Array)[(x.stage as SiteStage).way]
	var vol: VoxelVolume = st.built.volume
	var open := 0
	var y := (w.lo as Vector3i).y + 14
	for c: Vector3i in w.cells:
		if c.y == y and vol.get_voxel(c.x, c.y, c.z) == 0:
			open += 1
	var side := maxi((w.hi as Vector3i).x - (w.lo as Vector3i).x, (w.hi as Vector3i).z - (w.lo as Vector3i).z)
	return open > side * 6


func _save(vs: ValleySession) -> SiteDungeonSave:
	return SiteDungeonSave.of(vs)


func _reload(vs: ValleySession) -> ValleySession:
	var shared: Dictionary = JSON.parse_string(JSON.stringify(_save(vs).save_shared_dict()))
	if _plant == "forget":
		for id: Variant in (shared.get("sites", {}) as Dictionary):
			((shared.sites as Dictionary)[id] as Dictionary).erase("moment")
	var mine: Variant = JSON.parse_string(JSON.stringify(_save(vs).to_dict(0)))
	var vs2 := DelveBotRun.boot("")
	_save(vs2).load_shared_dict(shared)
	_save(vs2).from_dict(0, mine)
	return vs2


# ------------------------------------------------------------------ the passage

func _mine(plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var blank := JSON.stringify(_save(vs).save_shared_dict())
	var x := _place(vs, plan)
	var st: SiteStage = x.stage
	if st == null:
		_ok("MO3", false, "no stage in the mounted level")
		return
	_ok("MO7", not blank.contains("moment"), "a save in which nothing has happened has no such row")
	if st.best != null:
		Rig.freeze_others(st.best, [])
	var hero: RigActor = x.hero
	var n0 := 0
	var gate := st._way_at(n0)
	hero.global_position = _stand(x, gate, 0.6)
	var stood := hero.global_position.distance_to(gate)
	var early := await _until(st, "warn", 2.0)
	hero.global_position = _stand(x, gate, 3.2)
	var warned := await _until(st, "warn", 3.0)
	var gate_now := st._way_at(st.way)
	hero.global_position = gate_now + Vector3(0.0, 0.1, 0.0)           # he goes back into it in the last instant
	var on_him := await _until(st, "fall", 4.0) if _plant != "harsh" else true
	if _plant == "harsh":
		st._write("begun:%d" % st.way)
		st._go("run")
		st._fall()
		await _frames(3)
	var free0 := st._way_free(st.way)
	hero.global_position = _stand(x, gate_now, 3.4)
	hero.velocity = Vector3.ZERO
	var fell := await _until(st, "fall", 4.0) if _plant != "harsh" else true
	await _frames(2)
	_ok("MO3", not early and warned and not on_him and not free0 and fell and not _passes(x) and SiteMoments.begun(_save(vs).moment_tags(String(plan.site_id))) == st.way,
		"nothing while he stands %.1f m from the door (%s); warned %s; not on him in the way (fell: %s); then it falls (%s), passable %s, written %s" % [stood, not early, warned, on_him, fell, _passes(x), str(_save(vs).moment_tags(String(plan.site_id)))])
	var hp0 := hero.vitals.hp
	hero.vitals.hp = hero.vitals.max_hp
	await _until(st, "over", 12.0)
	var lost := hero.vitals.max_hp - hero.vitals.hp
	_ok("MO3", lost <= float((st.row.stones as Dictionary).hurt) * float((st.row.stones as Dictionary).n) + 0.01 and hero.vitals.hp > 0.0 and not hero.is_down(), "who stands still through all the stones loses %.0f of %.0f (%.0f before)" % [lost, hero.vitals.max_hp, hp0])

	# saved in the middle, loaded: the heap lies there
	var vs2 := _reload(vs)
	var y := _place(vs2, plan)
	var st2: SiteStage = y.stage
	_ok("MO7", st2 != null and st2.phase == "done" and st2.way == st.way and not _passes(y) and st2.points().has("dig"), "loaded after the fall: the heap lies in way %d (%s), it can be dug" % [st2.way, not _passes(y)])

	# from the far side of it, and by a second player
	for z: Dictionary in [{x = x, who = 0, side = 1.0}, {x = y, who = 1, side = -1.0}]:
		var X: Dictionary = z.x
		var S_: SiteStage = X.stage
		var way: Dictionary = (S_.m.ways as Array)[S_.way]
		var at := S_._way_at(S_.way) + Vector3(way.out as Vector3i) * 1.4 * float(z.side) + Vector3(0.0, 0.1, 0.0)
		(X.hero as RigActor).global_position = at
		var sd: ValleySiteDungeons = X.sd
		var u := sd.nearest_use(SLOT, at)
		for _k in 8:                                    # a trap or a chest beside the heap may be nearer: a step along it
			if String(u.get("id", "")) != "m|dig":
				at = S_._way_at(S_.way) + Vector3(way.out as Vector3i) * (1.4 - 0.1 * _k) * float(z.side) + Vector3(0.0, 0.1, 0.0)
				u = sd.nearest_use(SLOT, at)
		var said := sd.use_prompt(SLOT, u)
		var pulls := 0
		var last := {}
		while String(u.get("id", "")) == "m|dig" and pulls < 9:
			pulls += 1
			if _plant == "walled":
				continue
			last = sd.use_point(SLOT, "m|dig", int(z.who))
			u = sd.nearest_use(SLOT, at)
		var tags := _save(X.vs).moment_tags(String(plan.site_id))
		_ok("MO4", pulls == int((S_.row.dig as Dictionary).pulls) and _passes(X) and tags.has("dug") and String(last.get("text", "")) != "", "%s: \"%s\", %d pulls, open %s, written %s" % ["from the outside" if float(z.side) > 0.0 else "a second player from within", said, pulls, _passes(X), str(tags)])
	var vs3 := _reload(vs)
	var q := _place(vs3, plan)
	_ok("MO4", _passes(q) and (q.stage as SiteStage).points().is_empty(), "loaded again it is still open, and there is nothing to dig")
	await _end(q)
	await _end(y)
	await _end(x)

	# another player began it, elsewhere in the same place
	var vs4 := DelveBotRun.boot("")
	var o := _place(vs4, plan)
	(o.hero as RigActor).global_position = _stand(o, (o.stage as SiteStage)._way_at(0), 4.0)
	vs4.record_site_dungeon_progress(1, String(plan.site_id), "moment", "begun:0", {})
	var falls := await _until(o.stage, "fall", 3.0)
	vs4.record_site_dungeon_progress(1, String(plan.site_id), "moment", "begun:1", {})
	_ok("MO8", falls and _save(vs4).moment_tags(String(plan.site_id)) == ["begun:0"], "begun by the second player: it falls here too, and only once: %s" % str(_save(vs4).moment_tags(String(plan.site_id))))
	await _end(o)


# ------------------------------------------------------------------ the crew

func _crew(plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st: SiteStage = x.stage
	if st == null or st.best == null:
		_ok("MO5", false, "no stage, or nobody in the level")
		return
	var ids := st._riser_ids()
	var asleep := ids.filter(func(id: String) -> bool: return bool(st.best.find(id).get("dormant", false)) and not bool(st.best.find(id).alive))
	var hero: RigActor = x.hero
	hero.vitals.max_hp = 1.0e6
	hero.vitals.hp = 1.0e6
	hero.global_position = _stand(x, st._middle(), 4.5)
	Rig.freeze_others(st.best, ids)
	var up: Array = []
	var t := 0.0
	while t < 16.0 and up.size() < ids.size():
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		st.best.tick_combat(dt, Rig.rows(hero))
		for id: String in ids:
			if bool(st.best.find(id).alive) and not up.any(func(a: Array) -> bool: return a[0] == id):
				up.append([id, snappedf(t, 0.1)])
	var apart := up.size() < 2 or float(up[1][1]) - float(up[0][1]) > 0.8
	_ok("MO5", ids.size() == 3 and asleep.size() == 3 and up.size() == 3 and apart, "%d of %d lay still until he came; up one after another: %s" % [asleep.size(), ids.size(), str(up)])

	var y := _place(_reload(vs), plan)
	var st2: SiteStage = y.stage
	var awake := ids.filter(func(id: String) -> bool: return bool(st2.best.find(id).get("alive", false)) and not bool(st2.best.find(id).get("dormant", false)))
	_ok("MO7", awake.size() == 3 and st2.phase == "done", "loaded in the middle of the fight: %d of them are up" % awake.size())
	await _end(y)

	for id: String in ids:
		var rec := st.best.find(id)
		for _i in 40:
			if not bool(rec.alive):
				break
			st.best._damage_occupant(rec, 60.0, "crush", 0, Vector3.FORWARD, 0, "melee")
	var over := false
	for _i in 60 * 12:
		await physics_frame
		st.best.tick_combat(1.0 / 60.0, Rig.rows(hero))
		over = over or st.phase == "done"
		if over:
			break
	var key := SiteMoments.crew_key(st.built)
	var slain: Array = _save(vs).site_state(String(plan.site_id)).packs_slain
	var z := _place(_reload(vs), plan)
	var again := ((z.sd as ValleySiteDungeons).state(SLOT).occupants as Array).filter(func(r: Dictionary) -> bool: return String(r.pack_key) == key)
	_ok("MO5", over and slain.has(key) and again.is_empty(), "all down: it is over (%s), written %s, and they are not there again after a load (%d)" % [over, slain.has(key), again.size()])
	await _end(z)
	await _end(x)


# ------------------------------------------------------------------ the tide

func _level_at(x: Dictionary) -> float:
	var st: Dictionary = (x.sd as ValleySiteDungeons).state(SLOT)
	var m: Dictionary = st.built.moment
	var lv: PackedFloat32Array = (st.water_field as RefCounted).get("levels")
	return lv[(m.centre as Vector3i).z * (st.built.volume as VoxelVolume).get_size().x + (m.centre as Vector3i).x]


func _tide(plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st: SiteStage = x.stage
	if st == null:
		_ok("MO6", false, "no stage in the mounted level")
		return
	var low := _level_at(x)
	var keel := st._hull.global_position.y
	(x.hero as RigActor).global_position = _stand(x, st._middle(), 6.5)
	var began := await _until(st, "tide", 12.0)
	await _frames(60 * 4)
	var mid := _level_at(x)
	var y := _place(_reload(vs), plan)
	var over := await _until(st, "over", 20.0)
	var high := _level_at(x)
	_ok("MO6", began and over and mid > low and high > mid and (high - low) / 16.0 > 0.4 and st._hull.global_position.y > keel + 0.2, "the water rises %.2f m (%.1f, %.1f, %.1f), the hull %.2f m" % [(high - low) / 16.0, low, mid, high, st._hull.global_position.y - keel])
	_ok("MO7", is_equal_approx(_level_at(y), high) and (y.stage as SiteStage).phase == "done", "loaded while it rose: it stands at %.1f" % _level_at(y))
	await _end(y)
	await _end(x)
