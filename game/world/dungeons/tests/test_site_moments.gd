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
##   MO30 nothing of a moment stands on a way: a body's width stays free on every stair and before every door
##   MO9 the dark: every fire of the room goes out, the farthest first; two of the near ones are called; a hand lights a
##       cluster again and it burns after a load, the others stay out
##   MO10 the watchers: the heads follow him round the room, then all look at the door that leads on, also after a load
##   MO12 the kindling: low until he comes, then the nearest first, to the last; they burn on after a load
##   MO13 the machine: it stands until he comes, then turns; the hidden way of its level goes open, for good; it turns after a load
##   MO14 the crack: a hair first, then the gap, from the middle toward him; it hurts once and never kills; it lies there after a load
##   MO15 each moment is heard: every sound of its row once it has run (but what his hand does), the warning first; the
##       machine's own goes on in a player at its middle, also after a load
##   MO11 the call: those of the room come to him, then those near it; nobody of the level stands in what goes over
## Planted (`-- --plant=<name>`): `harsh` (it falls on whoever stands there) MO3 red; `forget` (the save loses the row) MO7
## red; `mute` (the warning is not heard) MO15 red; `walled` (the pulls do nothing) MO4 red; `deaf` (nobody hears the call) MO11 and MO9 red; `stiff` (the heads do not
## turn) MO10 red.
## godot --headless --path game --script res://world/dungeons/tests/test_site_moments.gd [-- --only=mine] [--seeds=N]

const SLOT := 1
const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const KINDS := ["mine", "barrow", "smugglers_cove", "catacomb", "crypt", "ruin_hideout", "warren", "beast_nest", "sewer",
	"siege_tunnel", "haunted_manor", "delve_hold", "vault_library", "fey_hollow", "lair", "cult_shrine", "insect_hive",
	"spire", "ice_cavern", "lava_depth"]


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
				"mine", "siege_tunnel": await _mine(_plans[kind])
				"barrow": await _crew(_plans[kind])
				"smugglers_cove": await _tide(_plans[kind])
				"catacomb", "haunted_manor": await _dark(_plans[kind])
				"delve_hold", "vault_library", "fey_hollow": await _kindle(kind, _plans[kind])
				"spire": await _machine(_plans[kind])
				"ice_cavern", "lava_depth": await _crack(kind, _plans[kind])
				"crypt", "lair": await _watchers(_plans[kind])
				_: await _called(kind, _plans[kind])
	_sounds()
	print("SUMMARY test_site_moments: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _table() -> void:
	var known := {}
	for f: String in ["sounds", "moment_sounds"]:
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://audio/%s.json" % f))
		for snd: Variant in ((doc as Dictionary).get("sounds", []) as Array):
			known[String((snd as Dictionary).get("name", ""))] = true
			known[String((snd as Dictionary).get("name", "")).rstrip("0123456789").trim_suffix("_")] = true      # (a base name picks a take)
	var bad: Array[String] = []
	var kinds: Dictionary = SiteMoments.table().get("kinds", {})
	for k: String in kinds:
		var r: Dictionary = kinds[k]
		if not String(r.get("stage", "")) in ["collapse", "crew", "tide", "dark", "kindle", "watchers", "call", "machine", "crack"] or String(r.get("line", "")) == "" or String(r.get("after", "")) == "":
			bad.append(k)
		for when: String in r.get("sounds", {}):
			if not known.has(String((r.sounds[when] as Array)[0])):
				bad.append("%s: no sound %s" % [k, (r.sounds[when] as Array)[0]])
	_ok("MO1", kinds.size() >= 3 and bad.is_empty(), "%d kinds with a stage %s" % [kinds.size(), str(bad)])


func _plan(kind: String, size: String, s: int) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "moment_%s_%s_%d" % [kind, size, s], seed = 7000 + s * 131, kind = kind, tier = 3 if size == "delve" else 1, size = size})
	rec["size"] = size
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


var _bridges := [0, 0]                            # bridges seen, and a box put on each that was found

func _levels() -> void:
	for kind: String in KINDS:
		if _only != "" and _only != kind:
			continue
		var n := 0
		var staged := 0
		var bad: Array[String] = []
		var bare: Array[String] = []
		var on_ways: Array[String] = []
		var found := false                            # planted: a box put on this level's own stair or door is found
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
					if m.has("lo") and not m.has("cracks"):   # a crack in the floor is walked over
						var way := SiteMoments.on_a_way(b, m.lo, m.hi)
						if way != "":
							on_ways.append("%s %d: %s" % [size, s, way])
					for st: Dictionary in b.get("stair_links", []):
						var f := (st.foot as Vector3i) - (b.origin as Vector3i)
						found = found or SiteMoments.on_a_way(b, f - Vector3i(3, 0, 3), f + Vector3i(3, 20, 3)) != ""
					for br: Dictionary in b.get("bridges", []):
						var q := ((br.lo as Vector3i) + (br.hi as Vector3i)) / 2 - (b.origin as Vector3i)
						_bridges[0] += 1
						_bridges[1] += int(SiteMoments.on_a_way(b, q - Vector3i(3, 12, 3), q + Vector3i(3, 12, 3)) != "")
					for d: Dictionary in b.get("doors", []):
						var g := (d.base as Vector3i) - (b.origin as Vector3i)
						found = found or SiteMoments.on_a_way(b, g - Vector3i(3, 0, 3), g + Vector3i(3, 20, 3)) != ""
					if not _plans.has(kind) or size == "hold" and s == 0:
						_plans[kind] = p
				for v: Variant in now.violations:
					if not (was.violations as Array).has(v) and not String(v).begins_with("HEADROOM_LOW"):
						bad.append("%s %d: %s" % [size, s, v])
		_ok("MO2", staged > 0 and staged * 2 >= n and bad.is_empty(), "%s: staged in %d of %d levels, new faults of the walk %s, no room in %s" % [kind, staged, n, str(bad), str(bare)])
		_ok("MO30", on_ways.is_empty() and found and _bridges[0] == _bridges[1], "%s: nothing of it stands on a stair, on a bridge or before a door %s; planted, one that does is found: %s, on a bridge %d of %d" % [kind, str(on_ways), found, _bridges[1], _bridges[0]])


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


var _bare: Dictionary = {}                 # the machine's level has no hidden way: nothing sinks
var _heard: Dictionary = {}                # kind -> [when ...] in the order asked for, of its first run


func _note_heard(st: SiteStage) -> void:
	var kinds: Dictionary = SiteMoments.table().get("kinds", {})
	for k: String in kinds:
		if String((kinds[k] as Dictionary).get("line", "")) == String(st.row.get("line", "?")):
			if String(st.m.get("secret", "?")) == "":
				_bare[k] = true
			var got := st.sounds_made.map(func(s: Array) -> String: return String(s[0]))
			if _plant == "mute":
				got = got.filter(func(w: String) -> bool: return w != "warn")
			if got.size() > (_heard.get(k, []) as Array).size():
				_heard[k] = got


## What each moment that was played has asked for, against its row.
func _sounds() -> void:
	var kinds: Dictionary = SiteMoments.table().get("kinds", {})
	for k: String in _heard:
		var row: Dictionary = (kinds[k] as Dictionary).get("sounds", {})
		var got: Array = _heard[k]
		var by_hand := ["dig"] + (["lit"] if String(kinds[k].stage) == "dark" else []) + (["open"] if _bare.has(k) else [])
		var missed := row.keys().filter(func(w: String) -> bool: return not got.has(w) and not by_hand.has(w))
		_ok("MO15", missed.is_empty() and (not row.has("warn") or got[0] == "warn"), "%s: %s; not heard: %s" % [k, got, missed])


func _end(x: Dictionary) -> void:
	if x.get("stage") is SiteStage:
		_note_heard(x.stage as SiteStage)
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


## He stands in the room, out from under the stones of way `n`: 3.2 m from it, or as much more as they reach.
func _step_clear(x: Dictionary, st: SiteStage, n: int, gate: Vector3) -> void:
	var hero: RigActor = x.hero
	var far := 3.2
	while far < 8.0:
		hero.global_position = _stand(x, gate, far)
		if not st._hero_in(n):
			return
		far += 0.4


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
	_step_clear(x, st, n0, gate)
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
	_step_clear(x, st, st.way, gate_now)
	hero.velocity = Vector3.ZERO
	var fell := await _until(st, "fall", 4.0) if _plant != "harsh" else true
	await _frames(2)
	_ok("MO3", not early and warned and not on_him and not free0 and fell and not _passes(x) and SiteMoments.begun(_save(vs).moment_tags(String(plan.site_id))) == st.way,
		"nothing while he stands %.1f m from the door (%s); warned %s; not on him in the way (fell: %s); then it falls (%s), passable %s, written %s; way %d of %d, in it '%s'" % [stood, not early, warned, on_him, fell, _passes(x), str(_save(vs).moment_tags(String(plan.site_id))), st.way, (st.m.ways as Array).size(), st._who_in(st.way)])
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
		var out := Vector3(way.out as Vector3i)
		var foot := S_._way_at(S_.way) + (Vector3.ZERO if float(z.side) > 0.0 else way.shift as Vector3) + Vector3(0.0, 0.1, 0.0)     # (before the stones, on his side)
		var at := foot + out * float(z.side) * 1.4
		(X.hero as RigActor).global_position = at
		var sd: ValleySiteDungeons = X.sd
		var u := sd.nearest_use(SLOT, at)
		for _k in 8:                                    # a trap or a chest beside the heap may be nearer: a step along it
			if String(u.get("id", "")) != "m|dig":
				at = foot + out * float(z.side) * (1.3 - 0.1 * _k)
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
	var free := 0                                    # a way nobody stands in: it does not fall on a beast either
	for i in ((o.stage as SiteStage).m.ways as Array).size():
		_step_clear(o, o.stage, i, (o.stage as SiteStage)._way_at(i))
		await _frames(2)
		if (o.stage as SiteStage)._who_in(i) == "":
			free = i
			break
	var other := "begun:%d" % (free + 1)
	vs4.record_site_dungeon_progress(1, String(plan.site_id), "moment", "begun:%d" % free, {})
	var falls := await _until(o.stage, "fall", 3.0)
	vs4.record_site_dungeon_progress(1, String(plan.site_id), "moment", other, {})
	_ok("MO8", falls and _save(vs4).moment_tags(String(plan.site_id)) == ["begun:%d" % free], "begun by the second player: it falls here too (%s, in it '%s'), and only once: %s" % [falls, (o.stage as SiteStage)._who_in(free), str(_save(vs4).moment_tags(String(plan.site_id)))])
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


# ------------------------------------------------------------------ the dark, the watchers, the call

func _dark(plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st := x.stage as SiteStageRooms
	if st == null:
		_ok("MO9", false, "no stage in the mounted level")
		return
	if _plant == "deaf":
		st.row = st.row.duplicate()
		st.row["come"] = 0
	var hero: RigActor = x.hero
	hero.global_position = _stand(x, _way_in(x), 1.5)
	var could := st._callable("near").size()
	var order: Array = []
	var on := func(what: String) -> void:
		order.append(what)
	st.happened.connect(on)
	var first := {}
	var t := 0.0
	while t < 14.0 and st.phase != "done":
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		for i in st.strengths().size():
			if st.strengths()[i] <= 0.0 and not first.has(i):
				first[i] = t
	var dark := 0
	for k: float in st.strengths():
		dark += 1 if k <= 0.0 else 0
	var far := -1
	var near := -1
	for i in st._lamps.size():
		var d := hero.global_position.distance_to(st._world((st._lamps[i] as Dictionary).at as Vector3))
		if far < 0 or d > hero.global_position.distance_to(st._world((st._lamps[far] as Dictionary).at as Vector3)):
			far = i
		if near < 0 or d < hero.global_position.distance_to(st._world((st._lamps[near] as Dictionary).at as Vector3)):
			near = i
	_ok("MO9", dark == st._lamps.size() and dark >= 3 and float(first.get(far, 99.0)) < float(first.get(near, -1.0)) and st.called.size() == mini(2, could),
		"%d of %d fires out, the farthest after %.1f s, the nearest after %.1f s; %d of %d near ones come; %s" % [dark, st._lamps.size(), first.get(far, -1.0), first.get(near, -1.0), st.called.size(), could, str(order)])
	# a hand lights one place again
	var ids := st.points().keys()
	var said := ""
	var reach_ok := true
	for id: String in ids:
		reach_ok = reach_ok and _stand(x, st.points()[id] as Vector3, 0.9).distance_to(st.points()[id] as Vector3) < ValleySiteDungeons.POINT_REACH_M
	if not ids.is_empty():
		said = String((x.sd as ValleySiteDungeons).use_point(SLOT, "m|" + String(ids[0]), 0).get("text", ""))
	var y := _place(_reload(vs), plan)
	var st2 := y.stage as SiteStageRooms
	var burns := 0
	for k2: float in st2.strengths():
		burns += 1 if k2 > 0.0 else 0
	_ok("MO9", reach_ok and said != "" and st2.phase == "done" and burns > 0 and st2.points().size() == ids.size() - 1, "\"%s\"; after a load %d of %d burn, %d places left to light; all within reach: %s" % [said, burns, st2._lamps.size(), st2.points().size(), reach_ok])
	await _end(y)
	await _end(x)


func _kindle(kind: String, plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st := x.stage as SiteStageRooms
	if st == null:
		_ok("MO12", false, "%s: no stage in the mounted level" % kind)
		return
	if _plant == "deaf":
		st.row = st.row.duplicate()
		st.row["come"] = 0
		st.row["over_s"] = 0.0
	var hero: RigActor = x.hero
	await _frames(3)
	var low := 0
	for k0: float in st.strengths():
		low += 1 if k0 < 0.3 else 0
	hero.global_position = _stand(x, _way_in(x), 1.5)
	var could := st._callable("near").size()
	var first := {}
	var t := 0.0
	while t < 16.0 and st.phase != "done":
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		for i in st.strengths().size():
			if st.strengths()[i] > 0.5 and not first.has(i):
				first[i] = t
	var full := 0
	var far := 0
	var near := 0
	for i in st._lamps.size():
		full += 1 if st.strengths()[i] == 1.0 else 0
		var d := hero.global_position.distance_to(st._world((st._lamps[i] as Dictionary).at as Vector3))
		if d > hero.global_position.distance_to(st._world((st._lamps[far] as Dictionary).at as Vector3)):
			far = i
		if d < hero.global_position.distance_to(st._world((st._lamps[near] as Dictionary).at as Vector3)):
			near = i
	var y := _place(_reload(vs), plan)
	await _frames(3)
	var again := 0
	for k2: float in (y.stage as SiteStageRooms).strengths():
		again += 1 if k2 == 1.0 else 0
	_ok("MO12", low == st._lamps.size() and full == low and float(first.get(near, 99.0)) < float(first.get(far, -1.0)) and st.called.size() == mini(2, could) and again == full,
		"%s: %d of %d low, then all but %d burn, the nearest after %.1f s, the farthest after %.1f s; %d of %d near ones come; %d burn after a load" % [kind, low, st._lamps.size(), st._lamps.size() - full, first.get(near, -1.0), first.get(far, -1.0), st.called.size(), could, again])
	await _end(y)
	await _end(x)


func _machine(plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st := x.stage as SiteStageRooms
	if st == null:
		_ok("MO13", false, "no stage in the mounted level")
		return
	await _frames(3)
	var still := st.turned()
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	bank.add_manifest("res://audio/moment_sounds.json")
	(x.v as Valley).sound_bank = bank
	var quiet: bool = not st.has_node(^"Loop_orrery_turns")
	var id := "secret:" + String(st.m.secret)
	var shut: bool = not (st.sd.state(SLOT).cleared as Dictionary).has(id)
	(x.hero as RigActor).global_position = _stand(x, _way_in(x), 1.5)
	if _plant == "stiff":
		st.m["rings"] = (st.m.rings as Array).map(func(r: Dictionary) -> Dictionary: return {rate = 0.0, tilt = r.tilt})
	await _until(st, "over", 14.0)
	var by := absf(st.turned()[0] - still[0])
	var open: bool = (st.sd.state(SLOT).cleared as Dictionary).has(id)
	var y := _place(_reload(vs), plan)
	var ys := y.stage as SiteStageRooms
	await _frames(30)
	var again := absf(ys.turned()[0])
	var still_open: bool = (ys.sd.state(SLOT).cleared as Dictionary).has(id)
	var hum := st.get_node_or_null(^"Loop_orrery_turns") as LoopVoice
	_ok("MO15", quiet and hum != null and hum.playing and hum.share == 1.0 and hum.global_position.distance_to(st._middle()) < 0.1 and ys.sounds_made.any(func(s: Array) -> bool: return s[0] == "turn"),
		"it is still until it turns, then it goes round at its middle, and after a load as well")
	_ok("MO13", still[0] == 0.0 and by > 1.0 and again > 0.05 and (id == "secret:" or shut and open and still_open),
		"the rings turn %.1f rad, after a load %.2f in half a second; the hidden way '%s' was shut %s, is open %s, after a load %s" % [by, again, id, shut, open, still_open])
	await _end(y)
	await _end(x)


func _crack(kind: String, plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st := x.stage as SiteStageRooms
	if st == null:
		_ok("MO14", false, "%s: no stage in the mounted level" % kind)
		return
	var hero: RigActor = x.hero
	hero.global_position = _stand(x, _way_in(x), 1.5)
	var warned := await _until(st, "warn", 6.0)
	var before := st.opened()
	await _until(st, "crack", 4.0)
	await _frames(20)
	var half := st.opened()
	var n := st.way
	hero.vitals.hp = 5.0
	st._bite(50.0)
	var lives := hero.vitals.hp > 0.0 and not hero.is_down()
	await _until(st, "over", 8.0)
	var y := _place(_reload(vs), plan)
	var ys := y.stage as SiteStageRooms
	await _frames(3)
	_ok("MO14", warned and before == 0.0 and half > 0.0 and half < 1.0 and st.opened() == 1.0 and lives and ys.way == n and ys.opened() == 1.0,
		"%s: a hair first (gap %.2f), then %.2f, then %.2f of %d pieces toward way %d of %d; he lives %s; after a load way %d, %.2f" % [kind, before, half, st.opened(), st._gaps.size(), n, (st.m.cracks as Array).size(), lives, ys.way, ys.opened()])
	await _end(y)
	await _end(x)


func _way_in(x: Dictionary) -> Vector3:
	var st: SiteStage = x.stage
	var rm: Dictionary = (st.built.rooms as Dictionary)[String(st.m.room)]
	return (x.sd as ValleySiteDungeons)._stand_world(SLOT, (rm.exits as Array)[0] as Vector3i)


func _watchers(plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st := x.stage as SiteStageRooms
	if st == null:
		_ok("MO10", false, "no stage in the mounted level")
		return
	if _plant == "stiff":
		st.row = st.row.duplicate()
		st.row["rate_deg"] = 0.0
	if st.best != null:
		Rig.freeze_others(st.best, [])
	var hero: RigActor = x.hero
	var mid := Vector3(st._middle().x, _way_in(x).y, st._middle().z)
	hero.global_position = _stand(x, mid, 0.5)
	await _until(st, "watch", 6.0)
	await _frames(60 * 6)
	var one := st.off_from(hero.global_position)
	hero.global_position = _stand(x, mid, 3.0)
	await _frames(60 * 4)
	var two := st.off_from(hero.global_position)
	var over := await _until(st, "over", 24.0)
	var last := st.off_from(st._tell())
	_ok("MO10", st._heads.size() >= 4 and one < 0.05 and two < 0.05 and over and last < 0.05, "%d heads; off him by %.2f and, when he has moved, %.2f; at the end off the door by %.2f" % [st._heads.size(), one, two, last])
	var y := _place(_reload(vs), plan)
	var st2 := y.stage as SiteStageRooms
	await _frames(3)
	_ok("MO10", st2.phase == "done" and st2.off_from(st2._tell()) < 0.05, "loaded again they still look at the door (%.2f)" % st2.off_from(st2._tell()))
	await _end(y)
	await _end(x)


func _called(kind: String, plan: Dictionary) -> void:
	var vs := DelveBotRun.boot("")
	var x := _place(vs, plan)
	var st := x.stage as SiteStageRooms
	if st == null or st.best == null:
		_ok("MO11", false, "%s: no stage, or nobody in the level" % kind)
		return
	if _plant == "deaf":
		st.row = st.row.duplicate()
		st.row["waves"] = []
	var hero: RigActor = x.hero
	hero.vitals.max_hp = 1.0e6
	hero.vitals.hp = 1.0e6
	hero.global_position = _stand(x, _way_in(x), 1.5)
	var here := st._callable("room").size()
	var near := st._callable("near").size()
	var at := {}
	for rec: Dictionary in st.best.occupants:
		at[String(rec.id)] = st.best.cell_to_world(rec.cell as Vector3).distance_to(hero.global_position)
	var stuck := 0
	var vol: VoxelVolume = st.built.volume
	for b: Array in st._boards:
		for rec2: Dictionary in st.best.occupants:
			if st.best.cell_to_world(rec2.cell as Vector3).distance_to((b[0] as Node3D).global_position) < 1.0:
				stuck += 1
	if here + near < 2:
		var began := await _until(st, "warn", 4.0)
		_ok("MO11", not began, "%s: only %d could come, and nothing happens" % [kind, here + near])
		await _end(x)
		return
	var t := 0.0
	while t < 22.0:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		st.best.tick_combat(dt, Rig.rows(hero))
	var came := 0
	for id: String in st.called:
		var rec3 := st.best.find(id)
		if float(at.get(id, 0.0)) < 4.0 or st.best.cell_to_world(rec3.cell as Vector3).distance_to(hero.global_position) < float(at[id]) - 1.0:
			came += 1
	var want := mini(here, int((st.row.waves[0] as Dictionary).n)) if not (st.row.waves as Array).is_empty() else 1
	var over_ok := st._boards.all(func(b2: Array) -> bool: return absf((b2[0] as Node3D).rotation.x) > 1.5)
	_ok("MO11", st.called.size() >= maxi(want, 2) and came * 4 >= st.called.size() * 3 and stuck == 0 and over_ok and vol != null,
		"%s: %d in the room and %d near; %d called, %d of them came nearer; %d boards over: %s; %d stood in them" % [kind, here, near, st.called.size(), came, st._boards.size(), over_ok, stuck])
	var y := _place(_reload(vs), plan)
	_ok("MO11", (y.stage as SiteStage).phase == "done", "%s: loaded again it does not begin a second time" % kind)
	await _end(y)
	await _end(x)
