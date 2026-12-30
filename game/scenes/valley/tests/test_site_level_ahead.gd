extends SceneTree
## The level behind a stair, built ahead on a worker while he fights on this one (ValleySiteDungeons.prefetch), headless.
##   LA1  a pack falls near the stair: the level ahead is kept, and no asking for it holds the frame up
##   LA2  planted (as it was): the same kill throws it away and the frame waits until its worker has built it to the end
##   LA3  he goes down: the level below stands whole, no body twice; the pack that fell above is still fallen when he comes back
##   LA4  a pack that falls down there is left out when that level is built ahead again
##   LA5  saved and gone back to: both packs stay fallen on both levels, and nothing stands twice
## godot --headless --path game --script res://scenes/valley/tests/test_site_level_ahead.gd

const ROWS := 8
const HELD_MS := 100.0          # an asking is a look into a list; the build it once waited for takes seconds

var _bad := 0
var _good := 0
var _dir := ""
var _lv: LivingValley = null


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	_good += int(c)
	_bad += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


func _peace() -> void:
	if not is_instance_valid(_lv) or _lv.player_actor == null:
		return
	var foes := _lv._dungeon_foes()
	for rec: Dictionary in foes.occupants if foes != null else []:
		rec.hold_t = 1e9


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


## Puts down one whole pack of the level that stands; its key, "" when none was there to put down.
func _kill(sd: ValleySiteDungeons, slot: int) -> String:
	var st: Dictionary = sd.state(slot)
	var best: DungeonBestiary = st.get("bestiary", null)
	if best == null:
		return ""
	for sp: String in (st.pack_bodies as Dictionary):
		var first: Array = (st.pack_bodies[sp] as Array)[0]
		var up: Array = best.occupants.filter(func(r: Dictionary) -> bool: return String(r.species) == sp and bool(r.alive) and not bool(r.get("boss", false)))
		if up.size() < int(first[1]) or int(first[1]) <= 0:
			continue
		var key := String(first[0])
		for i in int(first[1]):
			best._damage_occupant(up[i], 1.0e6, "slash", _lv.local_slot, Vector3.FORWARD, 0, "test")
		await _frames(2)
		return key
	return ""


## [the longest asking for the levels ahead over `n` frames in ms]: a frame of play asks once.
func _ask(sd: ValleySiteDungeons, slot: int, n: int) -> float:
	var worst := 0.0
	for _i in n:
		var t := Time.get_ticks_usec()
		sd.prefetch_links(slot, _lv.world.dungeon_entry(slot).origin, 1000.0)
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
		await physics_frame
	return worst


func _wait(sd: ValleySiteDungeons, slot: int, lv: int) -> bool:
	var t := Time.get_ticks_msec()
	while not sd.is_ready(slot, lv) and Time.get_ticks_msec() - t < 240000:
		await process_frame
	return sd.is_ready(slot, lv)


func _slain(site: String) -> Array:
	return SiteDungeonSave.of(_lv.session).site_state(site).get("packs_slain", [])


## The level that stands fields none of the packs `down`, and nobody twice.
func _whole(sd: ValleySiteDungeons, slot: int, down: Array) -> bool:
	var st: Dictionary = sd.state(slot)
	for list: Array in (st.get("pack_bodies", {}) as Dictionary).values():
		for p: Array in list:
			if down.has(String(p[0])):
				return false
	var ids := {}
	for r: Dictionary in st.occupants:
		if ids.has(String(r.id)):
			return false
		ids[String(r.id)] = true
	return bool(st.walk_ok) and (st.node as Node).is_inside_tree()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	_dir = OS.get_user_data_dir().path_join("site_ahead")
	DirAccess.make_dir_recursive_absolute(_dir)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.valley_seed = 1
	_lv.autosave_root = _dir.path_join("saves")
	_lv.prefs_dir = _dir.path_join("prefs")
	_lv.enable_autosave = false
	_lv.quick_save_base = _dir.path_join("quick.rlmsav")
	root.add_child(_lv)
	physics_frame.connect(_peace)
	await _frames(6)
	await _rows()
	root.remove_child(_lv)
	_lv.free()
	OS.move_to_trash(_dir)
	if _good + _bad < ROWS:
		print("  [FAIL] only %d of %d rows ran" % [_good + _bad, ROWS])
		_bad += 1
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)


func _rows() -> void:
	var vw := _lv.world
	vw.arrival_timeout_s = 280.0
	vw.ensure_dungeon(0)
	# a place of two levels at least with a pack on its first
	var slot := -1
	var next := -1
	var by := ""
	for e: Dictionary in vw.region.design.entrances:
		var s := int(e.slot)
		var site := vw.site_dungeons.site_for_slot(s) if vw.site_dungeons != null else {}
		if vw.site_dungeons != null and (site.is_empty() or (site.plan.levels as Array).size() < 2):
			continue
		vw.ensure_dungeon(s, vw.roster_spec(s))
		var sd0 := vw.site_dungeons
		if sd0 == null or not sd0.slots.has(s) or (sd0.state(s).get("pack_bodies", {}) as Dictionary).is_empty():
			continue
		for id: String in (sd0.state(s).built as Dictionary).get("link_points", {}):
			var t := sd0.link_target(s, id)
			if not t.is_empty() and int(t.level) != int(sd0.state(s).level):
				next = int(t.level)
				by = id
		if next >= 0:
			slot = s
			break
	var sd := vw.site_dungeons
	if slot < 0:
		_ok(false, "no place with two levels and a pack on its first")
		return
	vw.teleport_player(_lv.player_actor, vw.dungeon_entry(slot).origin)
	await _frames(20)
	var site_id := String(sd.state(slot).site_id)
	print("     %s, slot %d: level %d stands, level %d behind %s" % [site_id, slot, int(sd.state(slot).level), next, by])
	# --- LA1
	sd._drain(slot)
	sd.prefetch_links(slot, vw.dungeon_entry(slot).origin, 1000.0)
	var job: Dictionary = sd._pending[slot][next]
	var before := (job.slain as Array).duplicate()
	var plan0: Dictionary = job.plan
	var up := await _kill(sd, slot)
	var held := await _ask(sd, slot, 5)
	var kept := (sd._pending.get(slot, {}) as Dictionary).has(next) and is_same(sd._pending[slot][next], job)
	_ok(up != "" and _slain(site_id).has(up) and kept, "LA1 pack %s falls and the level ahead is kept (%s)" % [up, kept])
	_ok(held < HELD_MS, "LA1 the longest asking after it held the frame %.1f ms" % held)
	# --- LA2: ordered before the kill, and then the kill, as it was
	sd._drain(slot)
	ValleySiteDungeons.planted_throw = true
	sd.prefetch_links(slot, vw.dungeon_entry(slot).origin, 1000.0)
	var old: Dictionary = sd._pending[slot][next]
	old.slain = before
	old.plan = plan0
	var held_old := await _ask(sd, slot, 2)
	ValleySiteDungeons.planted_throw = false
	_ok(held_old > HELD_MS and not is_same(sd._pending[slot][next], old), "LA2 planted: thrown away, and the frame was held %.0f ms" % held_old)
	# --- LA3
	var t0 := Time.get_ticks_msec()
	while not sd._let_be.is_empty() and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	_ok(sd._let_be.is_empty(), "LA3 a worker that was let be is taken in when it is done")
	var ready := await _wait(sd, slot, next)
	var here := int(sd.state(slot).level)
	var down := sd.take_link(slot, by)
	_ok(ready and bool(down.ok) and int(sd.state(slot).level) == next and _whole(sd, slot, [up]), "LA3 he goes down to level %d: it stands whole" % next)
	vw.teleport_player(_lv.player_actor, down.at)
	# --- LA4: up again with that level waiting, a pack fallen below meanwhile
	var low := await _kill(sd, slot)
	var back_by := ""
	for id: String in (sd.state(slot).built as Dictionary).get("link_points", {}):
		var t := sd.link_target(slot, id)
		if not t.is_empty() and int(t.level) == here:
			back_by = id
	sd.prefetch(slot, here)
	await _wait(sd, slot, here)
	var again := sd.take_link(slot, back_by)
	_ok(bool(again.ok) and int(sd.state(slot).level) == here and _whole(sd, slot, [up, low]), "LA3 back up: pack %s is still fallen" % up)
	sd.prefetch(slot, next)
	await _wait(sd, slot, next)
	sd.take_link(slot, by)
	_ok(int(sd.state(slot).level) == next and _whole(sd, slot, [up, low]), "LA4 down again: pack %s that fell there is left out" % (low if low != "" else "(none was there)"))
	# --- LA5
	vw.teleport_player(_lv.player_actor, sd.entry_world(slot))
	await _frames(5)
	var saved := _lv.action_quick_save(true)
	var loaded := _lv.action_quick_load(true)
	t0 = Time.get_ticks_msec()
	await _frames(5)
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 280000:
		await process_frame
	vw = _lv.world
	vw.ensure_dungeon(slot, vw.roster_spec(slot))
	sd = vw.site_dungeons
	var good := bool(saved.get("ok", false)) and bool(loaded.get("ok", false)) and _slain(site_id).has(up) and (low == "" or _slain(site_id).has(low))
	var levels: Array = []
	for lv: int in [int(sd.state(slot).level), next if int(sd.state(slot).level) == here else here]:
		if int(sd.state(slot).level) != lv:
			sd.mount(slot, sd.state(slot).root, sd.state(slot).rel, lv)
		levels.append(int(sd.state(slot).level))
		good = good and _whole(sd, slot, [up, low])
	_ok(good and levels.has(here) and levels.has(next), "LA5 saved and gone back to: both stay fallen on levels %s, nobody twice" % str(levels))
	# the figure for a whole build of that level, to set against the two above
	sd._drain(slot)
	t0 = Time.get_ticks_msec()
	sd.prefetch(slot, here if int(sd.state(slot).level) == next else next)
	WorkerThreadPool.wait_for_task_completion(int(sd._pending[slot].values()[0].task))
	print("FIGURE held after a kill: now %.1f ms, as it was %.0f ms; a whole level takes its worker %d ms" % [held, held_old, Time.get_ticks_msec() - t0])
	sd._pending[slot].values()[0].task = -1
