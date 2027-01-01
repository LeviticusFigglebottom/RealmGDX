extends SceneTree
## Whoever has noticed the hero comes for him (cloud QA: the barrow's foes stood behind walls for half an hour, 2.4 to 3.7 m
## from him, without one blow). In the live valley, the hero walks by the W key alone from the door of the level to each foe
## in turn and stands still when one has noticed him; he cannot die, and a foe that has struck is taken out, so that every
## one of them has to come by itself. The Hollowbone Barrow and two generated levels of different kinds.
##   FC1  every foe has a way from the door to where it stands
##   FC2  every foe the hero woke began its first blow within NEAR_S of having had time to walk the way to him
##   FC3  each foe in turn with a wall between them, at most 6 m off: it comes round and strikes (or, where the way round is
##        too long to have heard him, does not know of him)
##   FC4  planted: the same with the paths taken away: they stand behind the wall
## godot --headless --path game --script res://scenes/valley/tests/test_foes_come.gd [-- slots=0,1,2]

const NEAR_S := 7.0              # notice, turn, the token's rounds and the wind-up
const HOLD := "move_forward"

var _p := 0
var _f := 0
var _planted := 0
var _stuck := 0
var _walled := 0                     # levels where one came round a wall
var lv: LivingValley
var a: RigActor


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _heal() -> void:
	a.vitals.hp = a.vitals.max_hp
	a.hp = a.vitals.max_hp


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var base := OS.get_user_data_dir().path_join("test_foes_come")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(10)
	a = lv.player_actor
	var w := lv.world
	w.arrival_timeout_s = 280.0
	var want: Array = []
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("slots="):
			want = Array(s.trim_prefix("slots=").split(",")).map(func(x: String) -> int: return int(x))
	if want.is_empty():
		want = [0]
		var kinds := {}
		for e: Dictionary in w.region.design.entrances:
			var sl := int(e["slot"])
			if want.size() >= 3 or sl == 0:
				continue
			if w.ensure_dungeon(sl, w.roster_spec(sl)) == null:
				continue
			var st := w.site_dungeons.state(sl)
			var kind := String((st.get("plan", {}) as Dictionary).get("kind", str(sl)))
			var b: Variant = st.get("bestiary", null)
			if not kinds.has(kind) and b is DungeonBestiary and _free(b as DungeonBestiary).size() >= 3:
				kinds[kind] = true
				want.append(sl)
				print("    slot %d is %s of kind %s" % [sl, st.get("site_id", ""), kind])
	for slot: int in want:
		await _level(slot)
	Input.action_release(HOLD)
	# (over the levels together: whether one wall can be slid round is that wall's luck, and a level may offer one case)
	_ok("FC4", _stuck >= 3, "planted, without the paths %d of %d stood behind their wall" % [_stuck, _planted])
	_ok("FC3", want.size() < 2 or _walled >= 2, "on %d of %d levels somebody came round a wall" % [_walled, want.size()])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _enter(slot: int) -> DungeonBestiary:
	var w := lv.world
	w.teleport_player(a, w.dungeon_entry(slot).origin)
	lv.set("_in_dungeon", true)
	await _phys(20)
	return w.bestiary_at(a.global_position)


## The bodies that go where they like. Who keeps a room or sleeps on a chest has rules of his own (test_db_posts_e2e).
func _free(b: DungeonBestiary) -> Array:
	return b.occupants.filter(func(r: Dictionary) -> bool: return bool(r.alive) and not bool(r.get("lurk", false)) and not bool(r.get("dormant", false)) \
			and not r.has("post") and not bool(r.get("asleep", false)) and not bool(r.get("unaware", false)))


func _level(slot: int) -> void:
	var b := await _enter(slot)
	if b == null:
		_ok("FC1", false, "slot %d has no foes to meet" % slot)
		return
	var lord := lv.world.barrow.boss_live() if slot == 0 and lv.world.barrow != null else null
	if lord != null and not lord.boss_rec().is_empty():      # cloud DB: the king keeps his seat and his dead stand back at his word;
		lord.finished = true                              # without his rules all of them come like any other body, and are asked to
		lord.boss_rec().erase("db_seated")
	var foes := _free(b)
	var door := b.world_to_cell(a.global_position)
	var cut_off: Array = []
	var locked: Array = []
	var all_open := DungeonPaths.build(b._stand_cols) if not b.paths.shut.is_empty() else null
	for r: Dictionary in foes:
		var way := b.paths.way(door, Vector3(r.cell))
		if way.is_empty() or way[-1].distance_to(Vector3(r.cell)) > 14.0:
			var free := all_open.way(door, Vector3(r.cell)) if all_open != null else PackedVector3Array()
			if not free.is_empty() and free[-1].distance_to(Vector3(r.cell)) <= 14.0:
				locked.append(r)               # behind a door that is still locked: he meets it when he has the key
				continue
			cut_off.append("%s %s, room %s, its place %.1f cells off, the way ends %.1f cells off at %s" % [r.id, r.cell, b.paths.room_at(Vector3(r.cell)), b.paths.graph.get_point_position(b.paths._near(Vector3(r.cell))).distance_to(Vector3(r.cell)), way[-1].distance_to(Vector3(r.cell)) if not way.is_empty() else -1.0, way[-1] if not way.is_empty() else Vector3.ZERO])
	_ok("FC1", cut_off.is_empty() and foes.size() >= 3, "slot %d: a way from the door to each of %d foes, but %d behind a locked door (%d places) %s" % [slot, foes.size(), locked.size(), b.paths.graph.get_point_count(), cut_off])
	for r2: Dictionary in locked:
		_reset(r2, Vector3(r2.home), true)
	foes = foes.filter(func(x: Dictionary) -> bool: return not locked.has(x))
	await _behind_walls(slot, b, foes)
	await _door_and_loss(slot, b, foes)
	await _cost(slot, b, foes)
	await _walk_in(slot, b, foes)


func _begun(r: Dictionary) -> bool:
	return int(r.swing_n) > 0 or String(r.special) != "" or bool(r.get("lunging", false))


func _reset(r: Dictionary, cell: Vector3, off := false) -> void:
	r.alive = not off
	r.awake = false
	r.cell = cell
	r.hold_t = 0.0
	r.reel_t = 0.0
	r.attack_t = -1.0
	r.seen_t = -1.0
	r.hurt_by_slot = -1
	r.swing_n = 0
	r.special = ""
	r.lunging = false
	r.rise_at = -1.0
	r.erase("way")
	(r.ai as MonsterAI).state = &"idle"


## One foe at a time, the hero set down on the other side of a wall from it.
func _behind_walls(slot: int, b: DungeonBestiary, foes: Array) -> void:
	var keep := b.paths
	var late: Array = []
	var came := 0
	var deaf := 0
	var worst := 0.0
	var stuck := 0
	var planted := 0
	var tried := 0
	for r: Dictionary in foes:
		_reset(r, Vector3(r.home), true)
	for r: Dictionary in foes:
		var home := Vector3(r.home)
		var spot := Vector3.INF
		var way_m := 0.0
		var best := -INF
		for k in 160:                           # the spot with the longest way round that is still near enough to hear him
			var ang := TAU * k * 0.618
			var c := home + Vector3(cos(ang), 0.0, sin(ang)) * (30.0 + (k % 9) * 8.0)
			c.y = float(keep.stand(c))
			if c.y < 0.0 or not keep.room_at(c) or not b.wall_between(home, c):
				continue
			var way := keep.way(home, c)
			if way.is_empty() or way[-1].distance_to(c) > 14.0 or b.wall_between(way[-1], c):      # (a way that ends on the other side of a thin wall is none)
				continue
			var m := DungeonPaths.length_of(way) / 16.0
			var near := m <= DungeonBestiary.WAKE_M * DungeonBestiary.WAY_ROUND * 0.9
			var worth := m if near else -m
			if worth > best:
				best = worth
				spot = c
				way_m = m
		if spot == Vector3.INF:
			continue
		tried += 1
		var hears := way_m <= DungeonBestiary.WAKE_M * DungeonBestiary.WAY_ROUND * 0.9
		for plant in ([false, true] if hears and planted < 4 else [false]):
			b.paths = null if plant else keep
			_reset(r, home)
			lv.world.teleport_player(a, b.cell_to_world(spot) + Vector3(0.0, 0.05, 0.0))
			await _phys(3)
			var t0 := b.sim_time
			var woke := INF
			var budget := way_m / (DungeonBestiary.AI_WALK_MPS * float(r.pace)) + NEAR_S
			while b.sim_time - t0 < budget and not _begun(r):
				_heal()
				if bool(r.awake):
					woke = minf(woke, b.sim_time - t0)
				await physics_frame
			var took := b.sim_time - t0
			if plant:
				planted += 1
				stuck += int(not _begun(r))
			elif not hears:
				deaf += int(not bool(r.awake))
			elif _begun(r):
				came += 1
				worst = maxf(worst, took)
			else:
				late.append("%s (%s) %.1f m by a way of %.1f m, %.1f m off after %.1f s, awake %s" % [r.id, r.species, home.distance_to(spot) / 16.0, way_m, b.cell_to_world(Vector3(r.cell)).distance_to(a.global_position), took, r.awake])
			_reset(r, home, true)
	b.paths = keep
	_walled += int(came > 0)
	_ok("FC3", late.is_empty() and (came > 0 or tried == 0), ("" if tried > 0 else "(no foe of this level has a wall within 6 m that a way leads round) ") + "slot %d: behind a wall %d came round and struck (the slowest after %.1f s), %d too far round to know of him %s" % [slot, came, worst, deaf, "; ".join(late.slice(0, 5))])
	_planted += planted
	_stuck += stuck
	print("    slot %d: planted, without the paths %d of %d stood behind the wall" % [slot, stuck, planted])
	for r: Dictionary in foes:
		_reset(r, Vector3(r.home))


## A door shut across the way between them, and the hero gone.
func _door_and_loss(slot: int, b: DungeonBestiary, foes: Array) -> void:
	var door := b.world_to_cell(lv.world.dungeon_entry(slot).origin)
	var r: Dictionary = {}
	var way := PackedVector3Array()
	for f: Dictionary in foes:
		_reset(f, Vector3(f.home), true)
		var w := b.paths.way(Vector3(f.home), door)
		if w.size() > 40 and w[-1].distance_to(door) < 14.0 and DungeonPaths.length_of(w) / 16.0 > 16.0 and way.is_empty():
			r = f
			way = w
	if way.is_empty():
		print("    slot %d: no foe with a long way to the door" % slot)
		return
	# he stands 7 m down the way; a shut door between them at 3.5 m
	var at := way[mini(way.size() - 1, _index_at(way, 7.0))]
	var mid := Vector3i(way[_index_at(way, 3.5)])
	var lo := mid - Vector3i(26, 6, 26)
	var hi := mid + Vector3i(26, 40, 26)
	if b.paths.in_shut(0, 0, 0) or (Vector3(r.home) - Vector3(mid)).length() < 42.0:
		lo = mid - Vector3i(20, 6, 20)
		hi = mid + Vector3i(20, 40, 20)
	b.paths.shut_door("test", lo, hi)
	_reset(r, Vector3(r.home))
	r.hurt_by_slot = lv.local_slot                 # (it knows of him, whatever stands between)
	lv.world.teleport_player(a, b.cell_to_world(at) + Vector3(0.0, 0.05, 0.0))
	await _phys(3)
	var through := false
	var inside_before := b.paths.in_shut(int(r.home.x), int(r.home.y), int(r.home.z))
	var t0 := b.sim_time
	while b.sim_time - t0 < 10.0:
		_heal()
		var c := Vector3(r.cell)
		through = through or b.paths.in_shut(roundi(c.x), roundi(c.y), roundi(c.z))
		await physics_frame
	var swung := _begun(r)
	b.paths.open_door("test")
	_reset(r, Vector3(r.home))
	r.hurt_by_slot = lv.local_slot
	t0 = b.sim_time
	while b.sim_time - t0 < 7.0 / DungeonBestiary.AI_WALK_MPS + NEAR_S and not _begun(r):
		_heal()
		await physics_frame
	_ok("FC6", not inside_before and not through and _begun(r), "slot %d: %s never stands in the shut door's place in 10 s (%s), and comes when it is open, after %.1f s" % [slot, r.id, "struck by another way" if swung else "it waited", b.sim_time - t0])
	# he is gone
	_reset(r, Vector3(r.home))
	lv.world.teleport_player(a, b.cell_to_world(way[_index_at(way, 4.0)]) + Vector3(0.0, 0.05, 0.0))
	await _phys(20)
	lv.world.teleport_player(a, b.cell_to_world(at) + Vector3(0.0, 0.05, 0.0))
	await _phys(50)
	var knew := bool(r.awake) and not _begun(r)
	lv.world.teleport_player(a, Vector3(lv.world.dungeon_entry(slot).origin) + Vector3(0.0, 200.0, 0.0))
	a.set_physics_process(false)
	a.global_position = b.cell_to_world(at) + Vector3(0.0, 400.0, 0.0)
	var closest := INF
	var last: Vector3 = r.get("last_hero", at)
	var back := INF
	t0 = b.sim_time
	while b.sim_time - t0 < 40.0:
		a.global_position = b.cell_to_world(at) + Vector3(0.0, 400.0, 0.0)
		closest = minf(closest, Vector3(r.cell).distance_to(last) / 16.0)
		if closest < 2.0 and Vector3(r.cell).distance_to(Vector3(r.home)) / 16.0 < 1.6 and back == INF:
			back = b.sim_time - t0
			break
		await physics_frame
	a.set_physics_process(true)
	_ok("FC7", knew and closest < 2.0 and back < 40.0, "slot %d: %s lost him: it went to %.1f m from where it last knew him, and was home after %.1f s" % [slot, r.id, closest, back])
	_reset(r, Vector3(r.home), true)
	lv.world.teleport_player(a, lv.world.dungeon_entry(slot).origin)
	await _phys(10)


func _index_at(way: PackedVector3Array, m: float) -> int:
	var l := 0.0
	for i in range(1, way.size()):
		l += way[i - 1].distance_to(way[i]) / 16.0
		if l >= m:
			return i
	return way.size() - 1


## What it costs a frame with every foe of the level awake and on its way, against the same without the paths.
func _cost(slot: int, b: DungeonBestiary, foes: Array) -> void:
	var keep := b.paths
	var row: Array = [{"slot": lv.local_slot, "actor": a, "untouchable": false}]
	var said: Array[String] = []
	b.hold_still = true                     # (the scene's own tick rests while this one is timed)
	for with_paths: bool in [false, true]:
		b.paths = keep if with_paths else null
		for r: Dictionary in foes:
			_reset(r, Vector3(r.home))
			r.hurt_by_slot = lv.local_slot
		b.hold_still = false
		var ms := PackedFloat32Array()
		for i in 360:
			_heal()
			var t0 := Time.get_ticks_usec()
			b.tick_combat(1.0 / 60.0, row)
			ms.append((Time.get_ticks_usec() - t0) / 1000.0)
		b.hold_still = true
		ms.sort()
		var sum := 0.0
		for v: float in ms:
			sum += v
		said.append("%s: mean %.2f, p95 %.2f, worst %.2f ms" % ["with ways" if with_paths else "without", sum / ms.size(), ms[int(ms.size() * 0.95)], ms[-1]])
	b.hold_still = false
	b.paths = keep
	for r: Dictionary in foes:
		_reset(r, Vector3(r.home), true)
	print("    COST slot %d, %d foes awake at once, a frame: %s; %d places, made in %.0f ms on the worker" % [slot, foes.size(), "; ".join(said), keep.graph.get_point_count(), keep.build_ms])


## The whole level by the W key.
func _walk_in(slot: int, b: DungeonBestiary, foes: Array) -> void:
	lv.world.teleport_player(a, lv.world.dungeon_entry(slot).origin)
	await _phys(20)
	for r0: Dictionary in foes:
		_reset(r0, Vector3(r0.home))
	var woke := {}
	var need := {}
	var struck := {}
	var late: Array = []
	var walked := 0.0
	var last := a.global_position
	var t0 := b.sim_time
	while struck.size() + late.size() < foes.size() and b.sim_time - t0 < 420.0:
		_heal()
		var waiting := false
		var goal: Dictionary = {}
		var goal_m := INF
		var me := b.world_to_cell(a.global_position)
		for r: Dictionary in foes:
			if struck.has(r.id) or late.has(r.id):
				continue
			if bool(r.awake) and not woke.has(r.id):
				woke[r.id] = b.sim_time
				var way := b.paths.way(Vector3(r.cell), me)
				need[r.id] = DungeonPaths.length_of(way) / 16.0 / (DungeonBestiary.AI_WALK_MPS * float(r.pace)) + NEAR_S
			if _begun(r):
				struck[r.id] = b.sim_time - float(woke.get(r.id, b.sim_time))
				for o: Dictionary in foes:           # (his turn is over: those who waited for him have theirs from now)
					if woke.has(o.id) and not struck.has(o.id):
						need[o.id] = float(need[o.id]) + 1.5
				_reset(r, Vector3(r.home), true)
				continue
			if woke.has(r.id):
				if bool(r.awake):
					waiting = true
				if b.sim_time - float(woke[r.id]) > float(need[r.id]):
					late.append(r.id)
					var due := float(woke[r.id]) + float(need[r.id])
					print("    late: %s (%s) %.1f m off, awake %s, state %s, due after %.1f s; who has the turn: %s" % [r.id, r.species, b.cell_to_world(Vector3(r.cell)).distance_to(a.global_position), r.awake, (r.ai as MonsterAI).state, float(need[r.id]),
						str(foes.filter(func(o: Dictionary) -> bool: return o.id != r.id and bool(o.awake)).map(func(o: Dictionary) -> String: return "%s %.1f m %s" % [o.id, b.cell_to_world(Vector3(o.cell)).distance_to(a.global_position), (o.ai as MonsterAI).state]))])
					# does he come at all? (he stands still for it, and is watched twenty seconds more)
					Input.action_release(HOLD)
					var next_s := 0.0
					while not _begun(r) and bool(r.awake) and b.sim_time - due < 20.0:
						_heal()
						if b.sim_time - due >= next_s:       # what he does meanwhile, twice a second
							next_s += 0.5
							var hc := b.world_to_cell(a.global_position)
							var w: Dictionary = r.get("way", {})
							print("      +%.1f s at %s, he at %s: %.2f m (reach %.2f) wall %s clear %s turn held %s still %.1f s round %s way %d of %d len %.1f whole %s state %s reel %.1f" % [b.sim_time - due, Vector3(r.cell).snapped(Vector3.ONE * 0.1), hc.snapped(Vector3.ONE * 0.1),
								Vector3(r.cell).distance_to(hc) / 16.0, float(r.radius) + DungeonBestiary.PLAYER_RADIUS_M + float(r.reach_m), b.wall_between(Vector3(r.cell), hc), b.paths.walk_clear(Vector3(r.cell), hc), b._token_held_by_other(r, b._rows),
								b.sim_time - float(r.get("still_t", b.sim_time)), r.get("round", false), int(w.get("i", -1)), (w.get("way", PackedVector3Array()) as PackedVector3Array).size(), float(w.get("len", -1.0)), w.get("whole", "-"), (r.ai as MonsterAI).state, float(r.reel_t)])
						await physics_frame
					print("    ... %s %s" % [r.id, "struck %.1f s after that" % (b.sim_time - due) if _begun(r) else "NEVER STRUCK in 20 s more, awake %s, %.1f m off" % [r.awake, b.cell_to_world(Vector3(r.cell)).distance_to(a.global_position)]])
					_reset(r, Vector3(r.home), true)
				continue
			var d := Vector3(r.cell).distance_to(me)
			if d < goal_m:
				goal_m = d
				goal = r
		if waiting or goal.is_empty():
			Input.action_release(HOLD)
			await physics_frame
			continue
		var pts := b.paths.way(me, Vector3(goal.cell))
		var i := 0
		while i < pts.size() - 1 and (me.distance_to(pts[i]) < 6.0 or b.paths.walk_clear(me, pts[i + 1])):
			i += 1
		if not pts.is_empty():
			var to := pts[i] - me
			lv.player_ctrl.cam_yaw = wrapf(atan2(to.x, to.z) + PI, -PI, PI)
		Input.action_press(HOLD)
		await _phys(4)
		walked += last.distance_to(a.global_position)
		last = a.global_position
	Input.action_release(HOLD)
	var times: Array = struck.values()
	times.sort()
	_ok("FC2", late.is_empty() and struck.size() == foes.size(), "slot %d: he walked %.0f m by the key; %d of %d foes noticed him and struck, median %.1f s, slowest %.1f s after it; late %s" % [slot, walked, struck.size(), foes.size(), times[times.size() / 2] if not times.is_empty() else -1.0, times[-1] if not times.is_empty() else -1.0, late])
	for r: Dictionary in foes:
		_reset(r, Vector3(r.home), true)
