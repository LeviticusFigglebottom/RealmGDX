extends RefCounted
## Debris settle round fires, as a budgeted work queue (M2 recheck: the old pass scanned a whole 33^3 box at
## once and took 9 ms median, p99 30-41 ms and 51-81 ms worst on a shared CPU).
##
## Rules (the same as the old full settle, MatterRegion.settle_unsupported + hanging_stubs, per spot box):
##   islands  a 6-connected component of solid cells inside a spot's box that touches no solid outside the box, no
##            rock or earth (GROUND) and not the sim's edge, and has at most `max_island` cells, falls as debris;
##   stubs    a solid cell in the box (not rock or earth) with nothing solid under it and at most one solid cell
##            among its other five neighbours falls, unless it already hung there when the spot was first scanned
##            (`keep`: a hat on a peg is content, not debris). A dropped stub's neighbours are checked again.
## Both rules only ever drop more as cells go, so applying them until nothing changes gives one result whatever the
## order: the queue's drained state is the old full settle's (gate: scenes/inn/tests/test_settle_drain.gd).
##
## The work, a little each sim tick under `budget_work` (work units, NOT wall time: the session journal replays
## the sim, so what settles on which tick must not depend on the CPU. A cell read is 1 unit, a stub test 7; 13000
## units are about 4 ms here):
##   - the sim's bricks (16^3 cells) under the spot boxes (each with a 1-cell rim) get a class mask (air/powder/
##     liquid, solid, rock/earth), shared by every box over them, scanned once when first needed;
##   - a new spot keeps a copy of those masks (its keep set is tested against it, cell by cell, only
##     where a stub is about to drop), and floods every component in its box once;
##   - after that only CHANGES are looked at: a brick the sim reports busy (a cell acted) or lit (burning) is
##     rescanned against its mask, and every cell whose class changed is an event in each box that holds it. An event
##     floods only the components next to it and tests only it and its six neighbours as stubs. A drop is an event
##     too (the cascade). Every `full_every` ticks every masked brick is rescanned anyway (a change the sim did not
##     report as busy: a spell's paint, say);
##   - every unit of work is small (one brick, a few rows, one flood of at most max_island cells, one stub test);
##     the budget is checked between units and inside the longer ones. Drained and quiet, it costs a brick lookup.

const PHASE_SOLID := 0
const AIR := 1                         # mask classes (0 = not scanned yet)
const SOLID := 2
const GROUND := 3
const N6 := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
const N5 := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]
const SCAN_LAYERS_PER_UNIT := 2        # brick layers (16x16 each) per scan/rescan unit at most (512 cells)
const ROWS_PER_UNIT := 16              # box rows per unit at most (the budget is checked per row)
const REGION_CELLS_PER_UNIT := 512     # cells per region-pass unit at most (budget checked every 32 cells & per flood)
const EVENTS_PER_UNIT := 24            # flood/stub steps per unit at most (the budget is checked per step)
const FLOOD_RESERVE := 2500            # defer starting a flood if remaining budget is under this (after doing work)
const SPOT_MAX_TICKS := 4              # ticks a busy spot keeps focus before rotating (lets stub passes finish)
const LIVE := 3                        # Spot.stage once its bricks are masked, its keep set taken, every component flooded
const STUB_PASS := 4                   # Spot.stage of a whole-box pass's second half (every cell tested as a stub)
const OVERFLOW := 300                  # pending events in one box past which it does a whole-box pass instead
const BRICK_EVENTS := 24              # changed cells of one brick past which a box takes the brick as one region
const RESCAN_EVERY := 3                # ticks between two change-driven rescans of one brick


class Spot:
	var c: Vector3i
	var lo: Vector3i                    # the box (the rules' domain)
	var hi: Vector3i
	var bd: Vector3i
	var elo: Vector3i                   # the box and a 1-cell rim (support from outside the box is seen)
	var ehi: Vector3i
	var stage := 0                      # 0 masks, 2 every component flooded once, 3 (LIVE) events only,
										# 4 (STUB_PASS) every cell tested as a stub (after a 2 from LIVE)
	var cur := 0
	var init_seen := PackedByteArray()
	var snap := {}                      # brick -> a copy of its mask when the spot was first scanned
	var keep := {}                      # cell -> true/false: a stub in `snap` (what hung there before), as tested
	var pending := {}                   # cell -> true: changed since it was last looked at
	var ev := Vector3i.ZERO             # the event being handled (when ev_k >= 0)
	var ev_k := -1                      # its next step: 0-6 floods (the cell, its neighbours), 7-13 stub tests
	var ticks_left := 900
	var passes := 0                     # whole-box passes after the first (diagnostics)
	var overflow := false               # too many events: a whole-box pass is due
	var dbricks := {}                   # brick -> true: many cells changed there; handled as one region (below)
	var db_on := false                  # a region pass under way: its box (the brick and a 1-cell rim, in the box),
	var db_lo := Vector3i.ZERO          # its phase (0 floods, 1 stubs), its cell cursor and its own `seen`
	var db_hi := Vector3i.ZERO
	var db_phase := 0
	var db_i := 0
	var db_seen := PackedByteArray()

	func busy() -> bool:
		return stage != 3 or overflow or not pending.is_empty() or ev_k >= 0 or db_on or not dbricks.is_empty()
	var bricks: Array[Vector3i] = []    # the sim bricks under the rim-expanded box

	func in_box(p: Vector3i) -> bool:
		return p.x >= lo.x and p.y >= lo.y and p.z >= lo.z and p.x <= hi.x and p.y <= hi.y and p.z <= hi.z

	func in_rim(p: Vector3i) -> bool:
		return p.x >= elo.x and p.y >= elo.y and p.z >= elo.z and p.x <= ehi.x and p.y <= ehi.y and p.z <= ehi.z

	func bi(p: Vector3i) -> int:
		return ((p.y - lo.y) * bd.z + (p.z - lo.z)) * bd.x + (p.x - lo.x)


var region: MatterRegion
var sim: Object
var half := Vector3i(16, 16, 16)       # box = centre +- half
var max_island := 1024
var budget_work := 14000               # work units per step() call (deterministic; ~3.5 ms un-preempted)
var full_every := 300                  # sim ticks between rescans of every masked brick (10 s at 30 Hz)
var no_cascade := false                # control (the drain gate must FAIL): a drop is not an event
var no_fair_sched := false             # control (the arson gate must FAIL): old unbudgeted note_bricks + strict stage-0
var cls := PackedByteArray()           # material id -> AIR / SOLID / GROUND
var spots: Array = []                  # [Spot]
var bmask := {}                        # brick -> PackedByteArray(4096) of classes ((y * 16 + z) * 16 + x)
var bspots := {}                       # brick -> [Spot] whose rim-expanded box overlaps it
var bdirty := {}                       # brick -> true: busy, lit or due a rescan
var brescan := {}                      # brick -> tick of its last change-driven rescan
var _scan_y := {}                      # brick -> next layer of a scan cut short by the deadline
var _scan_new := {}                    # brick -> its mask while its first scan is under way
var tick := 0
var _rr := 0
var _rr_ticks := 0
var _rr_live := 0                      # round-robin cursor for LIVE / STUB_PASS spots
var _rr_live_ticks := 0
var _rr_init := 0                      # cursor for stage-2 spots (finishes one to LIVE instead of thrashing 200)
var _exp_streak := 0                   # consecutive expiring-spot units (yields to stage-0 every 2 units)
var _note_w := 0                       # deterministic work units spent in note_bricks(), deducted from next step()
var _turn := 0
var _last_full := 0
# results and diagnostics
var settled := 0                       # cells dropped (islands and stubs)
var stubs_dropped := 0
var islands_dropped := 0
var events := 0                        # class changes found by rescans
var changes_found := 0                 # (drain's counter)
var floods := 0
var region_passes := 0
var scanned := 0                       # cells read by scans, rescans and floods
var last_us := 0
var note_max_us := 0                   # worst note_bricks() duration, usec (diagnostics)
var units := 0
var _w := 0                            # work units done so far (calibrated ~0.3 us/unit across scan, flood, stub)
var _work_start := 0                   # _w at start of the current step()
var _work_end := 0                     # a unit stops at its next check past this (it always does some work)
var _yield := false                    # set when deferring a flood to next tick to avoid overshooting budget
var _ev_seen := PackedByteArray()      # reused across _events() calls with generation stamps (zero alloc/memset)
var _ev_gen := 1
var slow_layers: Array = []           # diagnostics
var unit_max := {}                     # kind -> longest unit, usec (diagnostics)


func setup(p_region: MatterRegion) -> RefCounted:
	region = p_region
	sim = region.sim
	var n: int = region.phase_of.size()
	cls.resize(maxi(n, 256))
	cls.fill(AIR)
	for m in n:
		if m != 0 and region.phase_of[m] == PHASE_SOLID:
			cls[m] = GROUND if region._ground[m] else SOLID
	return self


# ------------------------------------------------------------------ spots

## A spot at a cell (a fire there). Returns it.
func add_spot(c: Vector3i, ticks := 900) -> Spot:
	var sp := Spot.new()
	var size: Vector3i = region.size
	sp.c = c
	sp.lo = (c - half).max(Vector3i.ZERO)
	sp.hi = (c + half).min(size - Vector3i.ONE)
	sp.bd = sp.hi - sp.lo + Vector3i.ONE
	sp.elo = (sp.lo - Vector3i.ONE).max(Vector3i.ZERO)
	sp.ehi = (sp.hi + Vector3i.ONE).min(size - Vector3i.ONE)
	sp.ticks_left = ticks
	for by in range(sp.elo.y >> 4, (sp.ehi.y >> 4) + 1):
		for bz in range(sp.elo.z >> 4, (sp.ehi.z >> 4) + 1):
			for bx in range(sp.elo.x >> 4, (sp.ehi.x >> 4) + 1):
				var bk := Vector3i(bx, by, bz)
				sp.bricks.append(bk)
				if not bspots.has(bk):
					bspots[bk] = []
				(bspots[bk] as Array).append(sp)
	spots.append(sp)
	return sp


func remove_spot(i: int) -> void:
	var sp: Spot = spots[i]
	spots.remove_at(i)
	for bk: Vector3i in sp.bricks:
		var l: Array = bspots.get(bk, [])
		l.erase(sp)
		if l.is_empty():
			bspots.erase(bk)
			bmask.erase(bk)
			bdirty.erase(bk)
			brescan.erase(bk)
			_scan_y.erase(bk)
			_scan_new.erase(bk)


## Bricks where something may have changed this tick: busy (a cell acted) or lit (burning). Only masked ones matter.
## Under heavy conflagration (`bdirty.size() >= 48`), queries are throttled and staggered away from `hot_spots(64)`
## (`sim_tick % 4 == 0`), and their deterministic work cost is deducted from the upcoming `step()` budget.
func note_bricks(sim_tick := -1) -> void:
	if bmask.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	if no_fair_sched:
		for d: Dictionary in sim.get_busy_bricks():
			if bmask.has(d.brick) and tick - int(brescan.get(d.brick, -99)) >= RESCAN_EVERY:
				bdirty[d.brick] = true
		if tick % RESCAN_EVERY == 0:
			for l: Dictionary in sim.get_lights(4096):
				var p: Vector3 = l.pos
				var bk := Vector3i(floori(p.x) >> 4, floori(p.y) >> 4, floori(p.z) >> 4)
				if bmask.has(bk) and tick - int(brescan.get(bk, -99)) >= RESCAN_EVERY:
					bdirty[bk] = true
		note_max_us = maxi(note_max_us, Time.get_ticks_usec() - t0)
		return
	var st := tick if sim_tick < 0 else sim_tick
	var congested := bdirty.size() >= 48
	var do_busy := (not congested) or (st % 4 == 1)
	var do_lights := (st % 4 == 2)
	if do_busy:
		var busy: Array = sim.get_busy_bricks()
		_note_w += busy.size() * 6
		for d: Dictionary in busy:
			var bk: Vector3i = d.brick
			if bmask.has(bk) and tick - int(brescan.get(bk, -99)) >= RESCAN_EVERY:
				bdirty[bk] = true
	if do_lights:
		var lights: Array = sim.get_lights(256 if congested else 512)
		_note_w += lights.size() * 6
		for l: Dictionary in lights:
			var p: Vector3 = l.pos
			var bk := Vector3i(floori(p.x) >> 4, floori(p.y) >> 4, floori(p.z) >> 4)
			if bmask.has(bk) and tick - int(brescan.get(bk, -99)) >= RESCAN_EVERY:
				bdirty[bk] = true
	note_max_us = maxi(note_max_us, Time.get_ticks_usec() - t0)


## Whether everything is drained: every spot live with nothing pending, and no brick due a rescan.
func idle() -> bool:
	if not bdirty.is_empty():
		return false
	for sp: Spot in spots:
		if sp.busy():
			return false
	return true


# ------------------------------------------------------------------ the step

## One tick's work, at most `budget` work units (a unit running when it runs out stops at its next check).
## Returns the units done.
func step(budget := -1) -> int:
	var b := budget_work if budget < 0 else budget
	if budget < 0 and _note_w > 0:
		b = maxi(3000, b - _note_w)
	_note_w = 0
	var t0 := Time.get_ticks_usec()
	_work_start = _w
	_work_end = _w + b
	_yield = false
	tick += 1
	var done := 0
	if spots.is_empty():
		last_us = 0
		return 0
	if tick - _last_full >= full_every:
		_last_full = tick
		for bk: Vector3i in bmask:
			bdirty[bk] = true
	var n := spots.size()
	_rr = _rr % n
	_rr_live = _rr_live % n
	_rr_init = _rr_init % n
	if no_fair_sched:
		done = _step_legacy(n)
		units += done
		last_us = Time.get_ticks_usec() - t0
		return done
	var live_ran := false
	while not _over():
		# 1. Expiring spots (ticks_left <= 0) get 2:1 priority over stage-0 of fresh spots so finished zones drain
		#    and retire promptly via spot_done() (releasing their bricks) instead of starving into forced eviction.
		#    When nothing is expiring, stage-0 mask/snapshot runs first so new spots capture their keep set cleanly.
		var first_s0: Spot = null
		for sp: Spot in spots:
			if sp.stage < 2:
				if first_s0 == null or (sp.ticks_left <= 0 and first_s0.ticks_left > 0):
					first_s0 = sp
					if sp.ticks_left <= 0:
						break
		var exp: Spot = _pick_expiring()
		if first_s0 != null and (exp == null or first_s0.ticks_left <= 0 or _exp_streak >= 2):
			var tu := Time.get_ticks_usec()
			_unit(first_s0)
			_note_unit("init", tu)
			_exp_streak = 0
			done += 1
			continue
		if exp != null:
			_exp_streak += 1
			if exp.busy():
				var ek := _spot_kind(exp)
				var te := Time.get_ticks_usec()
				_unit(exp)
				_note_unit(ek, te)
				done += 1
				continue
			var ebk := _first_dirty_brick(exp)
			if ebk.x >= 0:
				var tb := Time.get_ticks_usec()
				if _rescan_brick(ebk):
					bdirty.erase(ebk)
				_note_unit("rescan", tb)
				done += 1
				continue
		_exp_streak = 0
		# 3. Active spots: 1:2 rescan-to-spot balance; spot turns alternate LIVE/STUB_PASS (rotates after
		#    SPOT_MAX_TICKS) and stage-2 (finishes one spot to LIVE instead of thrashing hundreds in partial scan).
		_turn = (_turn + 1) % 3
		if not bdirty.is_empty() and _turn == 0:
			var bk := Vector3i.ZERO
			for k: Vector3i in bdirty:
				bk = k
				break
			var tb := Time.get_ticks_usec()
			if _rescan_brick(bk):
				bdirty.erase(bk)
			_note_unit("rescan", tb)
			done += 1
			continue
		var want_live := (_turn == 1)
		var picked := _find_spot(want_live, n)
		if picked < 0:
			picked = _find_spot(not want_live, n)
		if picked < 0:
			if not bdirty.is_empty():
				var bk2 := Vector3i.ZERO
				for k: Vector3i in bdirty:
					bk2 = k
					break
				var tb2 := Time.get_ticks_usec()
				if _rescan_brick(bk2):
					bdirty.erase(bk2)
				_note_unit("rescan", tb2)
				done += 1
				continue
			break
		var sp_cur: Spot = spots[picked]
		var was_stage := sp_cur.stage
		var was_db := sp_cur.db_on
		var kind := _spot_kind(sp_cur)
		var ts := Time.get_ticks_usec()
		_unit(sp_cur)
		_note_unit(kind, ts)
		done += 1
		if was_stage >= LIVE:
			live_ran = true
			_rr_live = picked
			if not sp_cur.busy() or (was_stage != LIVE and sp_cur.stage == LIVE) or (was_db and not sp_cur.db_on):
				_rr_live = (picked + 1) % n
				_rr_live_ticks = 0
		else:
			_rr_init = picked
			if sp_cur.stage >= LIVE:
				_rr_init = (picked + 1) % n
	if live_ran:
		_rr_live_ticks += 1
		if _rr_live_ticks >= SPOT_MAX_TICKS:
			_rr_live = (_rr_live + 1) % n
			_rr_live_ticks = 0
	units += done
	last_us = Time.get_ticks_usec() - t0
	return done


func _spot_kind(sp: Spot) -> String:
	if sp.stage == LIVE and (sp.db_on or not sp.dbricks.is_empty()) and not sp.overflow:
		return "region"
	return "events" if sp.stage == LIVE else "init"


func _first_dirty_brick(sp: Spot) -> Vector3i:
	for bk: Vector3i in sp.bricks:
		if bdirty.has(bk):
			return bk
	return Vector3i(-1, -1, -1)


## Expiring spot (ticks_left <= 0) most in need of drain work: busy spots first (lowest ticks_left), then quiet spots
## within 2 s of expiry that still have a dirty brick to rescan.
func _pick_expiring() -> Spot:
	var best_busy: Spot = null
	var best_dirty: Spot = null
	for sp: Spot in spots:
		if sp.ticks_left > 0 or sp.stage < 2:
			continue
		if sp.busy():
			if best_busy == null or sp.ticks_left < best_busy.ticks_left:
				best_busy = sp
		elif sp.ticks_left >= -60 and _first_dirty_brick(sp).x >= 0:
			if best_dirty == null or sp.ticks_left < best_dirty.ticks_left:
				best_dirty = sp
	return best_busy if best_busy != null else best_dirty


func _find_spot(want_live: bool, n: int) -> int:
	var start := _rr_live if want_live else _rr_init
	for k in n:
		var idx := (start + k) % n
		var sp: Spot = spots[idx]
		if want_live:
			if sp.stage >= LIVE and sp.busy():
				return idx
		else:
			if sp.stage == 2:
				return idx
	return -1


## Control `nofairsched`: previous strict stage-0 + single round-robin scheduler (without expiring drain priority).
func _step_legacy(n: int) -> int:
	var done := 0
	var idle_in_a_row := 0
	while not _over():
		var first: Spot = null
		for sp: Spot in spots:
			if sp.stage < 2:
				first = sp
				break
		if first != null:
			var tu := Time.get_ticks_usec()
			_unit(first)
			_note_unit("init", tu)
			done += 1
			continue
		_turn = (_turn + 1) % 3
		if not bdirty.is_empty() and (_turn == 0 or idle_in_a_row >= n):
			var bk := Vector3i.ZERO
			for k: Vector3i in bdirty:
				bk = k
				break
			var tb := Time.get_ticks_usec()
			if _rescan_brick(bk):
				bdirty.erase(bk)
			_note_unit("rescan", tb)
			done += 1
			continue
		if idle_in_a_row >= n:
			break
		var sp_rr: Spot = spots[_rr]
		var was_stage := sp_rr.stage
		var was_db := sp_rr.db_on
		var kind := _spot_kind(sp_rr)
		var te := Time.get_ticks_usec()
		var did := _unit(sp_rr)
		_note_unit(kind, te)
		if did:
			done += 1
			idle_in_a_row = 0
			if not sp_rr.busy() or (was_stage != LIVE and sp_rr.stage == LIVE) or (was_db and not sp_rr.db_on):
				_rr = (_rr + 1) % n
				_rr_ticks = 0
		else:
			idle_in_a_row += 1
			_rr = (_rr + 1) % n
			_rr_ticks = 0
	if done > 0:
		_rr_ticks += 1
		if _rr_ticks >= SPOT_MAX_TICKS:
			_rr = (_rr + 1) % n
			_rr_ticks = 0
	return done


func _over() -> bool:
	return _w >= _work_end or _yield


## True (and yields the rest of this tick) when starting a potentially large flood would push this step() far past
## its budget. Never yields near the start of a tick (_w <= _work_start + 256), guaranteeing forward progress.
func _need_flood_room() -> bool:
	if _w > _work_start + 256 and _w + FLOOD_RESERVE >= _work_end:
		_yield = true
		return true
	return false


func _note_unit(kind: String, t: int) -> void:
	var us := Time.get_ticks_usec() - t
	if us > int(unit_max.get(kind, 0)):
		unit_max[kind] = us


## Whether a spot has nothing left to do (it may expire): live, nothing pending, none of its bricks due a rescan.
func spot_done(sp: Spot) -> bool:
	if sp.busy():
		return false
	for bk: Vector3i in sp.bricks:
		if bdirty.has(bk):
			return false
	return true


## Backlog (diagnostics): spots not live yet, events pending, bricks due a rescan.
func backlog() -> Dictionary:
	var pend := 0
	var init := 0
	var regions := 0
	for sp: Spot in spots:
		pend += sp.pending.size()
		regions += sp.dbricks.size() + (1 if sp.db_on else 0)
		if sp.stage != LIVE:
			init += 1
	var passes := 0
	for sp: Spot in spots:
		passes += sp.passes
	return {spots = spots.size(), in_box_pass = init, pending = pend, bricks_due = bdirty.size(), bricks = bmask.size(), box_passes = passes, regions_due = regions, region_passes = region_passes}


## Runs until drained (tests and tools): every masked brick is rescanned until a whole round finds no change.
func drain(max_rounds := 1000) -> int:
	var rounds := 0
	while rounds < max_rounds:
		rounds += 1
		var fresh := false
		for sp: Spot in spots:
			fresh = fresh or sp.stage != LIVE
		for bk: Vector3i in bmask:
			bdirty[bk] = true
		changes_found = 0
		while not idle():
			step(1 << 30)
		if changes_found == 0 and not fresh:
			break
	return rounds


## One small unit of work for a spot. False if it had none.
func _unit(sp: Spot) -> bool:
	match sp.stage:
		0:
			_mask_bricks(sp)
			return true
		2:
			_init_cells(sp)
			return true
		STUB_PASS:
			_stub_cells(sp)
			return true
	if sp.overflow:
		# a burst of changes (a burning wall): one pass over the whole box costs less than thousands of events
		sp.overflow = false
		sp.pending.clear()
		sp.ev_k = -1
		sp.stage = 2
		sp.cur = 0
		sp.passes += 1
		sp.init_seen = PackedByteArray()
		sp.init_seen.resize(sp.bd.x * sp.bd.y * sp.bd.z)
		_w += 256
		return true
	if sp.db_on or not sp.dbricks.is_empty():
		_region_pass(sp)
		return true
	if not sp.pending.is_empty() or sp.ev_k >= 0:
		_events(sp)
		return true
	return false


## A changed brick as one region of a box: every cell of the brick and its 1-cell rim (inside the box) is an event at
## once: each solid component there flooded once (one `seen` for the whole region), then each cell tested as a stub.
## The same as an event per changed cell (an event floods and tests the cell and its six neighbours), for a burning
## brick whose thousands of changes would cost thousands of events. Resumable and bounded to REGION_CELLS_PER_UNIT
## cells per call, with the budget checked every 32 cells and after every flood.
func _region_pass(sp: Spot) -> void:
	if not sp.db_on:
		var bk := Vector3i.ZERO
		for k: Vector3i in sp.dbricks:
			bk = k
			break
		sp.dbricks.erase(bk)
		sp.db_lo = (bk * 16 - Vector3i.ONE).max(sp.lo)
		sp.db_hi = (bk * 16 + Vector3i(16, 16, 16)).min(sp.hi)
		sp.db_phase = 0
		sp.db_i = 0
		var need := sp.bd.x * sp.bd.y * sp.bd.z
		if sp.db_seen.size() != need:
			sp.db_seen = PackedByteArray()
			sp.db_seen.resize(need)
		else:
			sp.db_seen.fill(0)
		_w += 256
		sp.db_on = true
		region_passes += 1
		if sp.db_lo.x > sp.db_hi.x or sp.db_lo.y > sp.db_hi.y or sp.db_lo.z > sp.db_hi.z:
			sp.db_on = false
			return
	var d := sp.db_hi - sp.db_lo + Vector3i.ONE
	var dx := d.x
	var dz := d.z
	var dxz := dx * dz
	var n := dxz * d.y
	var i := sp.db_i
	var stop := mini(n, i + REGION_CELLS_PER_UNIT)
	var since := 0
	var lox := sp.lo.x
	var loy := sp.lo.y
	var loz := sp.lo.z
	var bx := sp.bd.x
	var bxz := bx * sp.bd.z
	var dblx := sp.db_lo.x
	var dbly := sp.db_lo.y
	var dblz := sp.db_lo.z
	var cur_bk := Vector3i(-1, -1, -1)
	var cur_bm: PackedByteArray
	while i < stop:
		if since >= 32:
			since = 0
			if _over():
				break
		var px := dblx + (i % dx)
		var py := dbly + (i / dxz)
		var pz := dblz + ((i / dx) % dz)
		var bk := Vector3i(px >> 4, py >> 4, pz >> 4)
		if bk != cur_bk:
			cur_bk = bk
			cur_bm = bmask[bk]
		var mk: int = cur_bm[((py & 15) * 16 + (pz & 15)) * 16 + (px & 15)]
		if sp.db_phase == 0:
			var lpi := (py - loy) * bxz + (pz - loz) * bx + (px - lox)
			if sp.db_seen[lpi] == 0 and mk == SOLID:
				_w += 3
				var p := Vector3i(px, py, pz)
				if cls[sim.get_cell(p)] == SOLID:
					if _need_flood_room():
						break
					_flood(sp, p, sp.db_seen)
					i += 1
					since = 32
					continue
			else:
				_w += 1
		else:
			if py > 0 and mk == SOLID:
				_w += 2
				var p := Vector3i(px, py, pz)
				if cls[sim.get_cell(p)] == SOLID and _stub_solid(p) and not _kept(sp, p):
					_drop(p, true)
			else:
				_w += 1
		i += 1
		since += 1
	scanned += i - sp.db_i
	sp.db_i = i
	if i >= n:
		if sp.db_phase == 0:
			sp.db_phase = 1
			sp.db_i = 0
		else:
			sp.db_on = false
			sp.db_seen = PackedByteArray()


# ------------------------------------------------------------------ masks

func _mi(p: Vector3i) -> int:
	return ((p.y & 15) * 16 + (p.z & 15)) * 16 + (p.x & 15)


## The mask class of a cell (its brick must be masked).
func _mcls(p: Vector3i) -> int:
	return (bmask[Vector3i(p.x >> 4, p.y >> 4, p.z >> 4)] as PackedByteArray)[_mi(p)]


## Stage 0: one brick under the spot not masked yet is scanned (no events). Done when all are.
func _mask_bricks(sp: Spot) -> void:
	for bk: Vector3i in sp.bricks:
		if not bmask.has(bk):
			_scan_brick(bk, false)
			return
	for bk: Vector3i in sp.bricks:
		sp.snap[bk] = (bmask[bk] as PackedByteArray).duplicate()   # 4 KB a brick (packed arrays are shared by reference)
	sp.stage = 2
	sp.cur = 0
	sp.init_seen.resize(sp.bd.x * sp.bd.y * sp.bd.z)
	_w += sp.bricks.size() * 24 + 256


## Scans a brick (the part inside the region) into its mask, up to SCAN_LAYERS_PER_UNIT 16x16 layers per unit:
## resumable (`_scan_y`), the budget checked after every layer. True when the brick is done. A new brick's mask goes
## into `bmask` only when whole. With `events_on`, each changed cell is an event in every box that holds it.
func _scan_brick(bk: Vector3i, events_on: bool) -> bool:
	var m: PackedByteArray
	if bmask.has(bk):
		m = bmask[bk]
	elif _scan_new.has(bk):
		m = _scan_new[bk]
	else:
		m = PackedByteArray()
		m.resize(4096)
		_scan_new[bk] = m
	var size: Vector3i = region.size
	var a := bk * 16
	var e := (a + Vector3i(15, 15, 15)).min(size - Vector3i.ONE)
	var changed: Array[Vector3i] = []
	var y0: int = _scan_y.get(bk, a.y)
	var y_stop := mini(e.y, y0 + SCAN_LAYERS_PER_UNIT - 1)
	var y := y0
	while y <= y_stop:
		if y > y0 and _over():
			break
		var tl := Time.get_ticks_usec()
		for z in range(a.z, e.z + 1):
			var i := ((y & 15) * 16 + (z & 15)) * 16
			for x in range(a.x, e.x + 1):
				var p := Vector3i(x, y, z)
				var k: int = cls[sim.get_cell(p)]
				if k != m[i]:
					if events_on:
						changed.append(p)
					m[i] = k
				i += 1
		_w += (e.x - a.x + 1) * (e.z - a.z + 1)
		var dl := Time.get_ticks_usec() - tl
		if dl > 5000 and slow_layers.size() < 20:
			slow_layers.append([dl, y - a.y, changed.size(), tick])
		y += 1
	scanned += (e.x - a.x + 1) * (y - y0) * (e.z - a.z + 1)
	var done := y > e.y
	if done:
		_scan_y.erase(bk)
		if _scan_new.has(bk):
			_scan_new.erase(bk)
			bmask[bk] = m
	else:
		_scan_y[bk] = y
	if not changed.is_empty():
		events += changed.size()
		changes_found += changed.size()
		var tp := Time.get_ticks_usec()
		var bk_active := (not no_fair_sched) and _bk_has_active(bk)
		for sp: Spot in bspots.get(bk, []):
			if bk_active and sp.ticks_left <= 0:
				continue
			_post(sp, changed, bk)
		var dp := Time.get_ticks_usec() - tp
		if dp > 5000 and slow_layers.size() < 20:
			slow_layers.append(["post", dp, changed.size(), tick])
	return done


func _bk_has_active(bk: Vector3i) -> bool:
	for sp: Spot in bspots.get(bk, []):
		if sp.ticks_left > 0:
			return true
	return false


## Changed cells become events of a spot (those in its rim-expanded box). A spot not masked yet needs none (its mask
## snapshot is taken after this change, and its first pass floods everything), nor one already past OVERFLOW (a
## whole-box pass is coming, and it looks at everything).
func _post(sp: Spot, cells: Array, bk := Vector3i(-1, -1, -1)) -> void:
	if sp.stage == 0 or sp.overflow:
		_w += 1
		return
	if bk.x >= 0 and cells.size() > BRICK_EVENTS:
		sp.dbricks[bk] = true               # (many cells of one brick: one region pass, not an event each)
		_w += 2
		return
	if sp.pending.size() + cells.size() > OVERFLOW:
		sp.overflow = true                  # (no inserts: a burning brick can change thousands of cells in 50 boxes)
		sp.pending.clear()
		_w += 4
		return
	_w += cells.size() * 2
	for p: Vector3i in cells:
		if sp.in_rim(p):
			sp.pending[p] = true


func _post_one(sp: Spot, p: Vector3i) -> void:
	if sp.stage == 0 or sp.overflow:
		_w += 1
		return
	if sp.pending.size() + 1 > OVERFLOW:
		sp.overflow = true
		sp.pending.clear()
		_w += 4
		return
	_w += 2
	if sp.in_rim(p):
		sp.pending[p] = true


## A rescan of a masked brick (resumable). True when done (or the brick is gone).
func _rescan_brick(bk: Vector3i) -> bool:
	if not bmask.has(bk):
		return true
	brescan[bk] = tick
	return _scan_brick(bk, true)


## Whether a cell already hung there when the spot was first scanned (MatterRegion.hanging_stubs over the spot's
## snapshot masks: ground holds, the sim's edge holds twice). Tested once per cell, when a stub there is about to drop.
func _kept(sp: Spot, p: Vector3i) -> bool:
	if sp.keep.has(p):
		_w += 1
		return sp.keep[p]
	_w += 8
	var size: Vector3i = region.size
	var k := false
	if p.y > 0 and _scls(sp, p) == SOLID and _scls(sp, p + Vector3i(0, -1, 0)) == AIR:
		var held := 0
		for d: Vector3i in N5:
			var q := p + d
			if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= size.x or q.y >= size.y or q.z >= size.z:
				held += 2
				break
			if _scls(sp, q) != AIR:
				held += 1
				if held > 1:
					break
		k = held <= 1
	sp.keep[p] = k
	return k


func _scls(sp: Spot, p: Vector3i) -> int:
	return (sp.snap[Vector3i(p.x >> 4, p.y >> 4, p.z >> 4)] as PackedByteArray)[_mi(p)]


## The keep set as a list (tests): every cell of the box that was a stub in the snapshot.
func keep_set(sp: Spot) -> Dictionary:
	var out := {}
	for y in range(sp.lo.y, sp.hi.y + 1):
		for z in range(sp.lo.z, sp.hi.z + 1):
			for x in range(sp.lo.x, sp.hi.x + 1):
				if _kept(sp, Vector3i(x, y, z)):
					out[Vector3i(x, y, z)] = true
	return out


## Stage 2, cell by cell of the box: every component flooded once (live cells; what holds is remembered across
## calls: a change after that is an event of its own). The budget is checked every row and after every flood.
func _init_cells(sp: Spot) -> void:
	var bx := sp.bd.x
	var bz := sp.bd.z
	var bxz := bx * bz
	var n := bxz * sp.bd.y
	var i := sp.cur
	var stop := mini(n, i + ROWS_PER_UNIT * bx)
	var since := 0
	var lox := sp.lo.x
	var loy := sp.lo.y
	var loz := sp.lo.z
	var cur_bk := Vector3i(-1, -1, -1)
	var cur_bm: PackedByteArray
	while i < stop:
		if since >= bx:
			since = 0
			if _over():
				break
		if sp.init_seen[i] == 0:
			var px := lox + (i % bx)
			var py := loy + (i / bxz)
			var pz := loz + ((i / bx) % bz)
			var bk := Vector3i(px >> 4, py >> 4, pz >> 4)
			if bk != cur_bk:
				cur_bk = bk
				cur_bm = bmask[bk]
			if cur_bm[((py & 15) * 16 + (pz & 15)) * 16 + (px & 15)] == SOLID:
				_w += 3
				var p := Vector3i(px, py, pz)
				if cls[sim.get_cell(p)] == SOLID:
					if _need_flood_room():
						break
					_flood(sp, p, sp.init_seen)
					i += 1
					since = bx
					continue
			else:
				_w += 1
		else:
			_w += 1
		i += 1
		since += 1
	sp.cur = i
	if i >= n:
		sp.init_seen = PackedByteArray()
		sp.cur = 0
		sp.stage = STUB_PASS if sp.passes > 0 else LIVE   # the first pass needs none: every stub then is kept


## Stage 4 (a whole-box pass after the first): every cell of the box tested as a stub, row by row.
func _stub_cells(sp: Spot) -> void:
	var rows := sp.bd.y * sp.bd.z
	var r0 := sp.cur
	var r1 := mini(r0 + ROWS_PER_UNIT, rows)
	for r in range(r0, r1):
		if r > r0 and _over():
			r1 = r
			break
		var y := sp.lo.y + r / sp.bd.z
		var z := sp.lo.z + r % sp.bd.z
		if y == 0:
			_w += 4
			continue
		var cur_bk := Vector3i(-1, -1, -1)
		var cur_bm: PackedByteArray
		var yz_off := ((y & 15) * 16 + (z & 15)) * 16
		for x in range(sp.lo.x, sp.hi.x + 1):
			var bk := Vector3i(x >> 4, y >> 4, z >> 4)
			if bk != cur_bk:
				cur_bk = bk
				cur_bm = bmask[bk]
			if cur_bm[yz_off + (x & 15)] == SOLID:
				_w += 2
				var p := Vector3i(x, y, z)
				if cls[sim.get_cell(p)] == SOLID and _stub_solid(p) and not _kept(sp, p):
					_drop(p, true)
			else:
				_w += 1
	scanned += (r1 - r0) * sp.bd.x
	sp.cur = r1
	if r1 >= rows:
		sp.stage = LIVE
		sp.cur = 0


# ------------------------------------------------------------------ events

## Events, one changed cell at a time: the components next to it, then it and its six neighbours as stubs. Reuses
## `_ev_seen` with a generation stamp per call (zero alloc/memset; inside a call nothing changes but our own drops,
## and each drop is itself a new event, handled in a later call). The budget is checked after every flood and stub
## test; an event cut short resumes where it stopped (Spot.ev / ev_k), so a call always makes progress and nothing
## is flooded twice for one event.
func _events(sp: Spot) -> void:
	var need := sp.bd.x * sp.bd.y * sp.bd.z
	if _ev_seen.size() < need or _ev_gen > 253:
		_ev_seen.resize(maxi(_ev_seen.size(), need))
		_ev_seen.fill(0)
		_ev_gen = 1
		_w += 256
	var g_in := _ev_gen
	var g_sup := _ev_gen + 1
	_ev_gen += 2
	var work := 0
	while work < EVENTS_PER_UNIT:
		if sp.ev_k < 0:
			if sp.pending.is_empty():
				return
			for p: Vector3i in sp.pending:     # (not keys(): a bulk change leaves thousands pending)
				sp.ev = p
				break
			sp.pending.erase(sp.ev)
			sp.ev_k = 0
			_w += 2
		while sp.ev_k < 14:
			if _w > _work_start and _over():
				return
			var j := sp.ev_k
			var q: Vector3i = sp.ev if j % 7 == 0 else sp.ev + N6[j % 7 - 1]
			if not sp.in_box(q):
				sp.ev_k = j + 1
				_w += 1
				continue
			if j < 7:
				if _ev_seen[sp.bi(q)] < g_in:
					_w += 3
					if cls[sim.get_cell(q)] == SOLID:
						if _need_flood_room():
							return
						_flood(sp, q, _ev_seen, g_in, g_sup)
						work += 1
				else:
					_w += 1
				sp.ev_k = j + 1
			else:
				sp.ev_k = j + 1
				work += 1
				if _stub(q) and not _kept(sp, q):
					_drop(q, true)
		sp.ev_k = -1


## settle_unsupported's flood from one cell (ground holds). Drops the component if nothing holds it up.
func _flood(sp: Spot, start: Vector3i, seen: PackedByteArray, g_in := 1, g_sup := 2) -> void:
	var tf := Time.get_ticks_usec()
	floods += 1
	var lox := sp.lo.x
	var loy := sp.lo.y
	var loz := sp.lo.z
	var hix := sp.hi.x
	var hiy := sp.hi.y
	var hiz := sp.hi.z
	var bx := sp.bd.x
	var bxz := sp.bd.x * sp.bd.z
	var sx: int = region.size.x
	var sy: int = region.size.y
	var sz: int = region.size.z
	var comp: Array[Vector3i] = [start]
	seen[(start.y - loy) * bxz + (start.z - loz) * bx + (start.x - lox)] = g_in
	var head := 0
	var reads := 0
	var supported := false
	while head < comp.size():
		var p: Vector3i = comp[head]
		head += 1
		for d: Vector3i in N6:
			var q: Vector3i = p + d
			if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= sx or q.y >= sy or q.z >= sz:
				supported = true                  # the sim boundary counts as ground
				break
			reads += 1
			var k: int = cls[sim.get_cell(q)]
			if k == AIR:
				continue
			if k == GROUND:
				supported = true                  # rock and earth hold whatever touches them
				break
			if q.x < lox or q.y < loy or q.z < loz or q.x > hix or q.y > hiy or q.z > hiz:
				supported = true                  # a solid outside the box holds it
				break
			var lqi := (q.y - loy) * bxz + (q.z - loz) * bx + (q.x - lox)
			var sv := seen[lqi]
			if sv == g_sup:
				supported = true                  # joins a component already found held up
				break
			if sv == g_in:
				continue
			seen[lqi] = g_in
			comp.append(q)
		if comp.size() > max_island:
			supported = true
		if supported:
			break
	scanned += reads
	_w += reads * 2 + comp.size() * 2
	if supported:
		for p2: Vector3i in comp:
			seen[(p2.y - loy) * bxz + (p2.z - loz) * bx + (p2.x - lox)] = g_sup
		_note_unit("flood", tf)
		return
	# unsupported island: drop cells and batch cascade events per brick
	var by_bk := {}
	for p: Vector3i in comp:
		if _drop_cell_only(p, false):
			islands_dropped += 1
			if not no_cascade:
				var bk := Vector3i(p.x >> 4, p.y >> 4, p.z >> 4)
				if not by_bk.has(bk):
					by_bk[bk] = [p]
				else:
					(by_bk[bk] as Array).append(p)
	for bk: Vector3i in by_bk:
		var cells: Array = by_bk[bk]
		var bk_active := (not no_fair_sched) and _bk_has_active(bk)
		for sp2: Spot in bspots.get(bk, []):
			if bk_active and sp2.ticks_left <= 0:
				continue
			_post(sp2, cells, bk)
	_note_unit("flood", tf)


## MatterRegion.hanging_stubs for one cell already known to be SOLID and inside the region.
func _stub_solid(c: Vector3i) -> bool:
	if c.y <= 0:
		return false
	var sz: Vector3i = region.size
	_w += 2
	if cls[sim.get_cell(Vector3i(c.x, c.y - 1, c.z))] != AIR:
		return false
	var held := 0
	for d: Vector3i in N5:
		var q := c + d
		if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= sz.x or q.y >= sz.y or q.z >= sz.z:
			held += 2
			break
		_w += 2
		if cls[sim.get_cell(q)] != AIR:
			held += 1
			if held > 1:
				break
	return held <= 1


## MatterRegion.hanging_stubs for one cell (live).
func _stub(c: Vector3i) -> bool:
	var sz: Vector3i = region.size
	if c.x < 0 or c.y <= 0 or c.z < 0 or c.x >= sz.x or c.y >= sz.y or c.z >= sz.z:
		return false
	_w += 2
	if cls[sim.get_cell(c)] != SOLID:
		return false
	return _stub_solid(c)


## Turns a cell to its debris and updates its brick mask (no cascade posting).
func _drop_cell_only(p: Vector3i, stub: bool) -> bool:
	var m: int = sim.get_cell(p)
	if cls[m] != SOLID:
		return false
	var into: int = region._debris_for(m)
	if into <= 0:
		return false
	sim.set_op_blame(sim.get_blame(p))
	sim.set_cell(p, into, false)
	sim.set_op_blame(0)
	_w += 10
	settled += 1
	if stub:
		stubs_dropped += 1
	var bk := Vector3i(p.x >> 4, p.y >> 4, p.z >> 4)
	if bmask.has(bk):
		var mm: PackedByteArray = bmask[bk]
		mm[_mi(p)] = cls[into]              # (in place: packed arrays are shared by reference)
	return true


## Turns a cell to its debris (MatterRegion.drop_cells: keeps its blame), and makes it an event in every box that
## holds it (its mask updated, so no rescan finds it again).
func _drop(p: Vector3i, stub: bool) -> bool:
	if not _drop_cell_only(p, stub):
		return false
	if not no_cascade:
		var bk := Vector3i(p.x >> 4, p.y >> 4, p.z >> 4)
		var bk_active := (not no_fair_sched) and _bk_has_active(bk)
		for sp: Spot in bspots.get(bk, []):
			if bk_active and sp.ticks_left <= 0:
				continue
			_post_one(sp, p)
	return true


# ------------------------------------------------------------------ reference (tests)

## The old full settle, to a fixed point (tests: the drain gate's reference). Per spot box in turn: islands
## (MatterRegion.settle_unsupported, ground holds), then stubs (MatterRegion.hanging_stubs, less the keep set)
## with the old pass's local cascade, kept inside the box; repeated until a whole round drops nothing.
static func full_settle(p_region: MatterRegion, boxes: Array, keeps: Array, p_max_island := 1024) -> Dictionary:
	var out := {rounds = 0, islands = 0, stubs = 0}
	while true:
		out.rounds += 1
		var n := 0
		for bi in boxes.size():
			var lo: Vector3i = boxes[bi][0]
			var hi: Vector3i = boxes[bi][1]
			var keep: Dictionary = keeps[bi]
			var isl := p_region.settle_unsupported(lo, hi, p_max_island, true)
			out.islands += isl
			n += isl
			var drop := []
			for s: Vector3i in p_region.hanging_stubs(lo, hi):
				if not keep.has(s):
					drop.append(s)
			while not drop.is_empty():
				var k := p_region.drop_cells(drop)
				out.stubs += k
				n += k
				var next := {}
				for c: Vector3i in drop:
					for s: Vector3i in p_region.hanging_stubs((c - Vector3i.ONE).max(lo), (c + Vector3i.ONE).min(hi)):
						if not keep.has(s):
							next[s] = true
				drop = next.keys()
		if n == 0 or out.rounds > 500:
			break
	return out
