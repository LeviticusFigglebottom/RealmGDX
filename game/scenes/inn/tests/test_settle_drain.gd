extends SceneTree
## Gate: the debris settle QUEUE (matter/settle_queue.gd), drained, leaves the inn byte-identical (every cell's material
## and blame, the whole region) to the OLD full settle (MatterRegion.settle_unsupported + hanging_stubs per spot box,
## repeated until nothing changes: SettleQueue.full_settle) on scripted fires in "One Evening at the Inn".
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_settle_drain.gd -- [nocascade]
## For each scenario (the strongroom door; the balcony deck at the stair head; a third fire in the hall's timber):
##   1. S0 = the region before the fire (the Bubble's own settle is off); the fire is lit with heat and burns for
##      `burn` sim seconds; the fire spots are collected every 4 ticks as the Bubble does (merged within 12 cells);
##      S = the region after it (frozen: no more sim ticks);
##   2. reference: S with each spot's keep set taken at S0 (stubs that hung there before the fire), full_settle;
##   3. bulk: back to S0, a fresh queue with the same spots drains there (its keep sets must equal the reference's),
##      then S is written and the queue drains;
##   4. gradual: back to S0, a fresh queue drains, then S is written in 12 slices (cells that became solid first, then
##      the rest in sweep order) with 3 budgeted steps (10000 work units, about 3 ms) after each, the changed bricks marked as the sim marks
##      them busy; then it drains.
## Bulk and gradual must equal the reference. With `nocascade` (a dropped cell is not an event) the gate must FAIL.
## Exit code = failures.

const SettleQueueT := preload("res://matter/settle_queue.gd")
var sc
var b
var region: MatterRegion
var sim: Object
var fails := 0
var nocascade := false


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	print(("    ok " if ok else "    x ") + msg)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	nocascade = "nocascade" in OS.get_cmdline_user_args()
	AudioServer.set_bus_mute(0, true)
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	sc.set("auto_local_player", false)
	root.add_child(sc)
	b = sc.bubble
	b.settle_off = true
	region = b.region
	sim = region.sim
	b.join_player(0, "Drain", "a grey hood", sc._mat_voxel, sc._mat_glow)
	await frames(30)
	var o: Dictionary = b.watch.openings[&"strongroom_door"]
	var door_c := Vector3i((o.from.x + o.to.x) / 2, o.from.y + 2, (o.from.z + o.to.z) / 2)
	var deck_c := region.cell_of(b.stair_top) + Vector3i(0, -1, 0)
	var bar_c := _wood_near(region.cell_of(b.door_at) + Vector3i(40, 6, 60))
	var t0 := Time.get_ticks_msec()
	await _scenario("strongroom door", door_c, 25.0)
	await _scenario("balcony deck at the stair head", deck_c, 20.0)
	if bar_c != Vector3i(-1, -1, -1):
		await _scenario("a third fire (the wood nearest 40 east, 60 north of the inn door)", bar_c, 20.0)
	print("SETTLE DRAIN: %s (%d failed) in %.0f s%s" % ["PASS" if fails == 0 else "FAIL", fails, (Time.get_ticks_msec() - t0) / 1000.0, " [control nocascade]" if nocascade else ""])
	quit(fails)


func _scenario(label: String, at: Vector3i, burn_s: float) -> void:
	print("%s: fire at cell %s (%s)" % [label, at, sim.get_material_name(sim.get_cell(at))])
	b.process_mode = Node.PROCESS_MODE_INHERIT
	var s0 := _snap()
	# light it: heat round the cell until something burns there, then let it burn
	var spots: Array[Vector3i] = []
	var lit := false
	var ticks := 0
	var t_end := int(burn_s * 30.0)
	while ticks < t_end:
		if not lit and ticks % 15 == 0:
			region.add_heat(0, region.cell_to_world(Vector3(at) + Vector3(0.5, 0.5, 0.5)), 3.0, 700.0)
		var tick0: int = region.tick
		await physics_frame
		if region.tick != tick0:
			ticks += region.tick - tick0
			if region.tick % 4 == 0:
				for sp: Dictionary in region.hot_spots(64):
					var col: Color = sp.color
					if sp.w < 0.3 or col.r < 0.8 or col.b > 0.6:
						continue
					lit = true
					var c := region.cell_of(sp.pos)
					var known := false
					for e: Vector3i in spots:
						if e.distance_squared_to(c) < b.SETTLE_MERGE * b.SETTLE_MERGE:
							known = true
					if not known:
						spots.append(c)
	b.process_mode = Node.PROCESS_MODE_DISABLED       # frozen: no sim ticks from here
	var s1 := _snap()
	var delta := _delta(s0, s1)
	print("  burned %.0f s: %d fire spots; %d cells changed (%d solids gone, %d new solids)" % [burn_s, spots.size(), delta.cells.size(), delta.removed, delta.added])
	if spots.is_empty():
		check(false, "%s: the fire caught (no fire spot was seen)" % label)
		return
	var boxes := []
	var keeps := []
	_restore(s0)
	for c: Vector3i in spots:
		var lo: Vector3i = (c - b.SETTLE_BOX).max(Vector3i.ZERO)
		var hi: Vector3i = (c + b.SETTLE_BOX).min(region.size - Vector3i.ONE)
		boxes.append([lo, hi])
		var k := {}
		for s: Vector3i in region.hanging_stubs(lo, hi):
			k[s] = true
		keeps.append(k)
	# reference: the old full settle on S
	_restore(s1)
	var tr := Time.get_ticks_msec()
	var ref := SettleQueueT.full_settle(region, boxes, keeps, b.SETTLE_ISLAND)
	var r_old := _snap()
	print("  reference (old full settle): %d island cells and %d stubs dropped in %d rounds, %.1f s" % [ref.islands, ref.stubs, ref.rounds, (Time.get_ticks_msec() - tr) / 1000.0])
	# bulk
	_restore(s0)
	var q := _queue(spots)
	q.drain()
	var keep_same := true
	for i in spots.size():
		var qk: Dictionary = q.keep_set(q.spots[i])
		if qk.size() != (keeps[i] as Dictionary).size():
			keep_same = false
		for kc in keeps[i]:
			if not qk.has(kc):
				keep_same = false
	var at_s0 := q.settled
	for c: Vector3i in delta.cells:
		_put(c, s1, _idx(c))
	var tq := Time.get_ticks_msec()
	var rounds := q.drain()
	var r_bulk := _snap()
	var diff_bulk := _compare(r_old, r_bulk)
	print("  queue, bulk: %d dropped at S0, %d after S (%d stubs); %d events, %d floods, %d cells read; drained in %d rounds, %.1f s" % [at_s0, q.settled - at_s0, q.stubs_dropped, q.events, q.floods, q.scanned, rounds, (Time.get_ticks_msec() - tq) / 1000.0])
	check(keep_same, "%s: the queue's keep sets (stubs before the fire) equal hanging_stubs at S0 in all %d boxes" % [label, spots.size()])
	check(ref.islands + ref.stubs > 0, "%s: the reference dropped something (%d cells): the scenario exercises the settle" % [label, ref.islands + ref.stubs])
	check(diff_bulk.n == 0, "%s: bulk, drained: byte-identical to the old full settle over the whole region (%d cells differ%s)" % [label, diff_bulk.n, ", e.g. %s" % [diff_bulk.sample] if diff_bulk.n > 0 else ""])
	# gradual
	_restore(s0)
	q = _queue(spots)
	q.drain()
	var order: Array = []
	for c: Vector3i in delta.cells:
		if _solid(s1.m[_idx(c)]) and not _solid(s0.m[_idx(c)]):
			order.append(c)
	var adds := order.size()
	for c: Vector3i in delta.cells:
		if not (_solid(s1.m[_idx(c)]) and not _solid(s0.m[_idx(c)])):
			order.append(c)
	var slices := 12
	var per := ceili(order.size() / float(slices))
	var worst_us := 0
	for k in slices:
		var hot := {}
		for c: Vector3i in order.slice(k * per, (k + 1) * per):
			_put(c, s1, _idx(c))
			hot[Vector3i(c.x >> 4, c.y >> 4, c.z >> 4)] = true
		for bk: Vector3i in hot:
			if q.bmask.has(bk):
				q.bdirty[bk] = true
		for i in 3:
			q.step(10000)
			worst_us = maxi(worst_us, q.last_us)
	q.drain()
	var r_grad := _snap()
	var diff_grad := _compare(r_old, r_grad)
	check(diff_grad.n == 0, "%s: gradual (12 slices, %d new solids first, 3 budgeted steps each, worst step %.1f ms), drained: byte-identical to the old full settle (%d cells differ%s)" % [label, adds, worst_us / 1000.0, diff_grad.n, ", e.g. %s" % [diff_grad.sample] if diff_grad.n > 0 else ""])
	# leave the world as the reference left it for the next scenario
	_restore(r_old)


func _queue(spots: Array) -> SettleQueueT:
	var q := SettleQueueT.new().setup(region)
	q.half = b.SETTLE_BOX
	q.max_island = b.SETTLE_ISLAND
	q.no_cascade = nocascade
	for c: Vector3i in spots:
		q.add_spot(c, 1 << 30)
	return q


func _solid(m: int) -> bool:
	return m != 0 and region.phase_of[m] == 0


func _idx(c: Vector3i) -> int:
	return (c.y * region.size.z + c.z) * region.size.x + c.x


## Every cell's material and blame.
func _snap() -> Dictionary:
	var n: int = region.size.x * region.size.y * region.size.z
	var m := PackedByteArray()
	m.resize(n)
	var bl := PackedByteArray()
	bl.resize(n)
	var i := 0
	for y in region.size.y:
		for z in region.size.z:
			for x in region.size.x:
				var c := Vector3i(x, y, z)
				m[i] = sim.get_cell(c)
				bl[i] = sim.get_blame(c)
				i += 1
	return {m = m, bl = bl}


func _delta(a: Dictionary, c: Dictionary) -> Dictionary:
	var out := {cells = [], removed = 0, added = 0}
	var am: PackedByteArray = a.m
	var cm: PackedByteArray = c.m
	var ab: PackedByteArray = a.bl
	var cb: PackedByteArray = c.bl
	var sx: int = region.size.x
	var sz: int = region.size.z
	for i in am.size():
		if am[i] != cm[i] or ab[i] != cb[i]:
			out.cells.append(Vector3i(i % sx, i / (sx * sz), (i / sx) % sz))
			var was := _solid(am[i])
			var now := _solid(cm[i])
			if was and not now:
				out.removed += 1
			elif now and not was:
				out.added += 1
	return out


func _put(c: Vector3i, snap: Dictionary, i: int) -> void:
	sim.set_op_blame(snap.bl[i])
	sim.set_cell(c, snap.m[i], false)
	sim.set_op_blame(0)


func _restore(snap: Dictionary) -> void:
	var now := _snap()
	for c: Vector3i in _delta(now, snap).cells:
		_put(c, snap, _idx(c))


func _compare(a: Dictionary, c: Dictionary) -> Dictionary:
	var d := _delta(a, c)
	var sample := []
	for p: Vector3i in d.cells.slice(0, 4):
		var i := _idx(p)
		sample.append("%s %s/%s" % [p, sim.get_material_name(a.m[i]), sim.get_material_name(c.m[i])])
	return {n = d.cells.size(), sample = sample}


## The nearest wood cell to a point (within 24 cells), or (-1, -1, -1).
func _wood_near(c: Vector3i) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var bd := 1 << 30
	for y in range(c.y - 12, c.y + 13, 2):
		for z in range(c.z - 24, c.z + 25, 2):
			for x in range(c.x - 24, c.x + 25, 2):
				var p := Vector3i(x, y, z)
				if not region.inside_cell(p):
					continue
				var m: int = sim.get_cell(p)
				if m != 0 and sim.get_material_name(m) == "wood":
					var d := p.distance_squared_to(c)
					if d < bd:
						bd = d
						best = p
	return best
