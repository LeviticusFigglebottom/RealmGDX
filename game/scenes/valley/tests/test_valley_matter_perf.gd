extends SceneTree
## ws6b gates for the valley's matter cost (docs/slice/ws6b/README.md; budgets.json `site_ladder`, MAGIC.md §9):
##   1. The degrade ladder: worker step costs over 22 / 30 / 95 ms (p95 over 2 s) move a site to "ease" / "strain" /
##      "overload", and it comes back down once the cost has been calm for a whole window. At "overload" a new Flame
##      ignition fizzles with a tell; at "ease" new casts are scaled to radius x0.8.
##   2. Determinism: the same Flame cast at the cottage door, stepped SYNC (main thread) and ASYNC (worker thread,
##      double-buffered, meshes built on the worker) for the same fixed step schedule, ends in the same burn (SHA-256
##      of the site's voxels and the burnt share of the house).
##   3. A full house fire, live-like: async stepping with the ladder on and the site's look built (ValleyMatterView),
##      frames paced at 60 fps. The main thread's matter cost per frame (tick + mesh swaps) has p95 <= 4 ms
##      (budgets.json site_ladder.main_ms_target; the PC lead's target). The cost the main thread would have paid
##      stepping synchronously (the worker's step + the post-step) is reported next to it ("before").
##   4. MatterWatch moves a fire to where it burns now (it kept the first detection's position before).
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_matter_perf.gd  (exit = failures)

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const P_ACTOR := 1
const SAME_STEPS := 420              # 14 s after the cast: the door burnt through, the fire spreading
const FIRE_STEPS := 1500             # 50 s of matter time: the house fully involved (M0_PERF heavy fire)
const WALL_CAP_MS := 420000          # stop the live-like run after 7 minutes of wall time on a slow box
const FRAME_US := 16667

var checks := 0
var fails := 0


func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	var data := MagicData.new().load_all()
	_ladder(data)
	var h_sync := _same_schedule(reg, data, false)
	var h_async := _same_schedule(reg, data, true)
	print("BURN_HASH sync %s lost %d%% | async %s lost %d%%" % [h_sync.hash, h_sync.lost, h_async.hash, h_async.lost])
	_ok(h_sync.hash == h_async.hash and h_sync.lost == h_async.lost and h_sync.ticks == h_async.ticks,
		"same seed, same %d-step schedule: the async (worker) burn equals the sync burn (%s, %d%% of the house lost)" % [SAME_STEPS, String(h_sync.hash).left(16), h_sync.lost])
	_full_fire(reg, data)
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


# ------------------------------------------------------------------ 1. the ladder

func _ladder(data: MagicData) -> void:
	var l := ValleyMatterLadder.new().load_from(data.budgets)
	_ok(l.rungs.size() == 4 and l.id() == "full" and is_equal_approx(l.main_ms_target, 4.0),
		"budgets.json site_ladder loads: %s, main thread target %.1f ms" % [l.rungs.map(func(r: Dictionary) -> String: return "%s>%.0fms@%.0fHz" % [r.id, r.when_step_p95_ms, r.step_hz]), l.main_ms_target])
	var t := 0.0
	for ms: float in [25.0, 35.0, 120.0]:
		for k in 90:
			t += 1.0 / 30.0
			l.record(t, ms)
	var up := l.changes.map(func(c: Dictionary) -> String: return String(c.to))
	_ok(up == ["ease", "strain", "overload"], "worker steps at 25 / 35 / 120 ms climb the ladder to ease, strain, overload %s" % [up])
	for k in 600:
		t += 1.0 / 30.0
		l.record(t, 5.0)
	_ok(l.id() == "full", "after calm steps (5 ms) it comes back down to full %s" % [l.changes.map(func(c: Dictionary) -> String: return String(c.to))])
	var flap := ValleyMatterLadder.new().load_from(data.budgets)
	t = 0.0
	for k in 300:
		t += 1.0 / 30.0
		flap.record(t, 23.0 if k % 2 == 0 else 20.0)
	_ok(flap.changes.size() <= 1, "a cost hovering at the 22 ms edge does not flap (%d changes)" % flap.changes.size())


# ------------------------------------------------------------------ 2. sync == async on a fixed schedule

func _same_schedule(reg: MatterRegistry, data: MagicData, async: bool) -> Dictionary:
	var r: RefCounted = Rig.new()
	r.setup({}, reg, data)
	var c: ValleySpellCaster = r.caster
	c.async_step = async
	c.ladder_frozen = true
	if async:
		root.add_child(c)
	r.player(0, P_ACTOR, r.yard(1.5, 4.0))
	c.select_spell(0, 0)
	r.cast_at(0, r.door_low_world())
	if async:
		for k in SAME_STEPS:
			c.step_async_once()
	else:
		r.run(SAME_STEPS)
	var site: ValleyMatterSite = r.site
	var out := {hash = _burn_hash(site), lost = _lost(site), ticks = site.region.tick}
	if async:
		root.remove_child(c)
	r.free_all()
	return out


static func _stats(a: PackedFloat32Array) -> Dictionary:
	if a.is_empty():
		return {n = 0, median = 0.0, p95 = 0.0, max = 0.0}
	var b := a.duplicate()
	b.sort()
	return {n = b.size(), median = b[b.size() / 2], p95 = b[mini(b.size() - 1, int(b.size() * 0.95))], max = b[b.size() - 1]}


static func _burn_hash(site: ValleyMatterSite) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(site.region.volume.get_data())
	return hc.finish().hex_encode()


static func _lost(site: ValleyMatterSite) -> int:
	var fp: Dictionary = site.watch.footprints[site.footprint_name]
	var cb := site.region.count_box(fp.from, fp.to, int(fp.stride))
	return clampi(100 - int(100.0 * float(cb.solid) / maxf(1.0, float(fp.base_solid))), 0, 100)


# ------------------------------------------------------------------ 3. + 4. a full house fire, live-like

func _full_fire(reg: MatterRegistry, data: MagicData) -> void:
	var r: RefCounted = Rig.new()
	var c := ValleySpellCaster.new().setup({registry = reg, data = data, visuals = true, async_step = true})
	r.caster = c
	root.add_child(c)
	r.site = c.add_site({id = Rig.SITE.id, kind = Rig.SITE.type, seed = Rig.SITE.seed, xf = c.site_xf(Rig.SITE)})
	var site: ValleyMatterSite = r.site
	var eye: Vector3 = r.yard(1.5, 9.0, 1.7)
	c.eye_fn = func() -> Vector3: return eye
	r.player(0, P_ACTOR, r.yard(1.5, 4.0))
	var first_pos := {}
	site.watch.fire_started.connect(func(f: Dictionary) -> void: first_pos[int(f.id)] = f.pos)
	var view := c.view_of(site.site_id) as ValleyMatterView
	_ok(view != null and view.drawn_chunks() > 0, "async: the site's look is a ValleyMatterView, its first meshes built (%d chunks)" % (view.drawn_chunks() if view else 0))
	c.select_spell(0, 0)
	var cast: Dictionary = r.cast_at(0, r.door_low_world())
	_ok(bool(cast.matter), "Flame cast at the cottage door (async site)")
	var t_start := Time.get_ticks_msec()
	var frames := 0
	var burn_peak := 0.0
	var moved := 0.0
	var ladder_log := []
	var all_main := PackedFloat32Array()     # every frame of the fire (the caster keeps a rolling window)
	var all_join := []
	var all_before := PackedFloat32Array()   # every step's sync-equivalent cost
	var tick_max := 0.0                      # the worst frame's tick (joins, post-step, kick) and view swaps, apart
	var views_max := 0.0
	c.ladder_changed.connect(func(id: String, info: Dictionary) -> void: ladder_log.append("%s@%.0fs(p95 %.0f ms)" % [id, float(info.t), float(info.p95)]))
	while c.steps < FIRE_STEPS and Time.get_ticks_msec() - t_start < WALL_CAP_MS:
		var f0 := Time.get_ticks_usec()
		var joins := c.steps
		var tt := Time.get_ticks_usec()
		c.tick(1.0 / 60.0)
		var tv := Time.get_ticks_usec()
		c.update_views(eye, 1.0 / 60.0)
		tick_max = maxf(tick_max, (tv - tt) / 1000.0)
		views_max = maxf(views_max, (Time.get_ticks_usec() - tv) / 1000.0)
		all_main.append(c.main_ms[c.main_ms.size() - 1])
		all_join.append(c.steps != joins)
		all_before.append_array(c.step_ms.slice(c.step_ms.size() - (c.steps - joins)) if c.steps > joins else PackedFloat32Array())
		frames += 1
		if frames % 120 == 0:
			c.join_step()           # a quiet point to read the sim (not counted: update_views closed the frame)
			burn_peak = maxf(burn_peak, site.burning_estimate())
			for id: int in site.watch.fires:
				if first_pos.has(id):
					moved = maxf(moved, (site.watch.fires[id].pos as Vector3).distance_to(first_pos[id]))
		var spent := Time.get_ticks_usec() - f0
		if spent < FRAME_US:
			OS.delay_usec(FRAME_US - spent)
	c.join_step()
	var wall_s := (Time.get_ticks_msec() - t_start) / 1000.0
	var main := _stats(all_main)
	var worker := c.perf_report(0, "worker")
	var before := _stats(all_before)
	var post := c.perf_report(0, "post")
	var join_frames := PackedFloat32Array()
	var quiet_frames := PackedFloat32Array()
	for i in all_main.size():
		if bool(all_join[i]):
			join_frames.append(all_main[i])
		else:
			quiet_frames.append(all_main[i])
	var jf := _stats(join_frames)
	var qf := _stats(quiet_frames)
	var top := all_main.duplicate()
	top.sort()
	top.reverse()
	var lost := _lost(site)
	print("FIRE_PERF %d frames in %.0f s wall, %d matter steps (%.1f s of fire), burning peak %.0f cells, house lost %d%%" % [frames, wall_s, c.steps, c.steps / 30.0, burn_peak, lost])
	print("FIRE_PERF main thread per frame (after): median %.3f p95 %.3f max %.2f ms (n %d)" % [main.median, main.p95, main.max, main.n])
	print("FIRE_PERF sync-equivalent per step (before: what the main thread paid stepping in place): median %.2f p95 %.2f max %.2f ms" % [before.median, before.p95, before.max])
	print("FIRE_PERF main frames that took a step in: median %.3f p95 %.3f max %.2f (n %d) | other frames: median %.3f p95 %.3f max %.2f (n %d) | post-step p95 %.2f max %.2f | 5 worst frames %s" % [jf.median, jf.p95, jf.max, jf.n, qf.median, qf.p95, qf.max, qf.n, post.p95, post.max, top.slice(0, 5)])
	print("FIRE_PERF worker per step: median %.2f p95 %.2f max %.2f ms | ladder %s | final rung %s" % [worker.median, worker.p95, worker.max, ladder_log, c.ladder.id()])
	var parts := PackedStringArray()
	for k: String in c.post_parts:
		var e: Dictionary = c.post_parts[k]
		parts.append("%s max %.2f@step%d mean %.3f" % [k, float(e.max), int(e.at), float(e.total) / maxf(1.0, float(e.n))])
	print("FIRE_PERF post-step by part: %s | worst tick %.2f ms, worst view swaps %.2f ms" % [", ".join(parts), tick_max, views_max])
	_ok(c.steps >= 300 and burn_peak > 3000.0, "the house fire ran (%d steps, %.0f burning cells at peak, %d%% lost)" % [c.steps, burn_peak, lost])
	_ok(int(main.n) > 600 and float(main.p95) <= 4.0,
		"main-thread matter cost per frame through the fire: p95 %.3f ms <= 4 ms (median %.3f, max %.2f; sync-equivalent p95 was %.1f ms)" % [main.p95, main.median, main.max, before.p95])
	_ok(moved > 0.5, "MatterWatch moves a fire to where it burns now (furthest move %.1f m from its first sighting)" % moved)
	# The overload rung: new ignitions fizzle with a tell; ease: radius x0.8 on new casts.
	var magic: MagicSystem = c.magic_of[site.site_id]
	var tells := []
	magic.tell.connect(func(k: StringName, _p: Vector3, _s: String) -> void: tells.append(k))
	c.ladder_frozen = true
	c.ladder.force("overload")
	c.select_spell(0, 0)
	r.cast_at(0, r.yard(-2.0, 2.0, 0.3))
	for k in 60:
		c.step_once()
	_ok(tells.has(&"fizzle"), "at 'overload' a new Flame ignition fizzles with a tell %s" % [tells])
	c.ladder.force("ease")
	c.step_once()
	_ok(is_equal_approx(magic.radius_scale, 0.8), "at 'ease' new casts are scaled to radius x%.2f" % magic.radius_scale)
	root.remove_child(c)
	r.free_all()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + what)
