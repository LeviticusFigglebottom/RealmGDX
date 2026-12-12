extends Node
## Whole-reachable-area fall sweep of "One Evening at the Inn", run INSIDE the inn scene (so it also runs in the
## exported build: `REALM_M2.exe --headless --fixed-fps 60 -- --test-sweep minutes=3 seed=777`; inn_evening.gd
## adds it, tests/test_fall.gd drives it from the editor binary). TWO player slots, driven only by commands through
## each slot's CommandSource (the keyboard's path), so every protection is exercised per slot.
##
## A FALL is, on any physics frame, for either slot: the four voxels over the feet solid (sunk 0.25 m; its centre column),
## no solid voxel under it, outside the volume, under the kill plane (InnEvening.out_of_world: judged against what
## is DRAWN, not against the physics shapes), or a safety-net respawn (the net is a backstop: the sweep wants 0).
##   0 hold      from the first placed frame, before the region collision is complete, both slots sprint and jump
##               in 8 directions, slot 0 from the spawn and slot 1 from the balcony (where only the region's
##               collision holds a body up): frames held, fenced, falls
##   1 coverage  every upward voxel surface with headroom in the reachable area must have collision under it (a
##               short downward ray), every 8 voxels
##   2 grid      every reachable standing spot on a 32-voxel grid (flood from the spawn over the voxels on a 16-voxel
##               grid): both slots sprint 1 s from each with a jump
##   3 edges     off the balcony's front edge, across the region seams (tunnel C into the inn, the guest-room wing)
##               and off the stair's sides
##   4 drops     3 m drops onto spots of the inn, balcony and stair
##   5 stairs    walk (no jump) up the inn stair from its foot at three lateral offsets and back down
##   6 door      burn the strongroom door (kindle by command, step back), wait for the flames, then each slot walks
##               through the burnt doorway and back (a phantom wall = blocked for 4 s); floating debris near the
##               door (unsupported solid islands the fire left, still hanging 10 s later) and the collision under
##               the doorway re-checked with a slot standing at it
##   7 random    a seeded walk / sprint / jump / crouch / dodge run for `minutes`, both slots at once, each re-seeded
##               every 20 s at a random reachable spot
## Prints "INN FALL SWEEP: PASS|FAIL ..." and, with quit_when_done, quits with exit code 0 / 1.
## `phases=door,random` (development) runs only those phases after the hold.

signal finished(fails: int)

const S := 1.0 / 16.0
const InnT := preload("res://scenes/inn/inn_evening.gd")
const CollisionStreamT := preload("res://actors/player/collision_stream.gd")
const GRID := 16                      # voxels between reachable-spot columns
const HEAD := 26                      # voxels of headroom a standing spot needs

var scene: Node3D
var quit_when_done := false
var minutes := 3.0
var seed_value := 4242
var falls := 0
var blocked := 0                      # door crossings that never got through (phantom wall)
var floating := 0                     # floating debris cells near the burnt door
var uncovered := 0                    # drawn floor surfaces with no collision
var unreached := 0                    # floors of the inn the sweep never stood on (flood) or dropped onto (drops)
var stubs := 0                        # single cells the fire left hanging by the burnt door (new since before it)
var slow_settle := 0                  # 1 when the debris settle's 99th percentile or worst call is over its limit
## The settle queue (matter/settle_queue.gd) runs every sim tick under a 3 ms budget. Limits since 2026-12-11 (the M2
## recheck): p99 <= 15 ms and the worst call <= 30 ms, also with another process loading the CPU. (Before: p99 <= 30
## and no limit on the worst; the old pass measured p99 30-41 ms and 51-81 ms worst on a shared CPU, `oldsettle`.)
const SETTLE_P99_MS := 15.0
const SETTLE_WORST_MS := 30.0
const SETTLE_BUDGET_MS := 15.0         # calls over this are counted and logged
var settle_stats := {}
var phase_falls := {}
var lines: Array[String] = []
var result := {}
var b                                 # the InnBubble
var slots: Array = []                 # [{slot, actor, src, last_ok}]
var stands: Array = []                # reachable standing spots (world, feet)
var _phase := ""
var _park := Vector3.INF             # where the other slot waits while one walks a stair or a doorway (the flood's start)
var only: Array = []                  # `phases=door,random` (development): run only these (hold always runs)
var _net0 := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("minutes="):
			minutes = a.substr(8).to_float()
		if a.begins_with("seed="):
			seed_value = a.substr(5).to_int()
		if a.begins_with("phases="):
			only = Array(a.substr(7).split(","))
	_run.call_deferred()


func log_line(s: String) -> void:
	print(s)
	lines.append(s)


func frames(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame


func V(x: float, y: float, z: float) -> Vector3:
	return scene.vpos(Vector3(x, y, z))


# ------------------------------------------------------------------ driving (commands only)

func _send(i: int, op: StringName, args := {}) -> void:
	(slots[i].src as CommandSource).send(op, args)


func _go(i: int, yaw: float, sprint := false) -> void:
	_send(i, &"look", {"yaw": yaw, "pitch": 0.0})
	_send(i, &"move", {"dir": Vector3(sin(yaw), 0, cos(yaw)), "sprint": sprint})


func _stop(i: int) -> void:
	_send(i, &"move", {"dir": Vector3.ZERO, "sprint": false})
	_send(i, &"crouch", {"on": false})


func _stop_all() -> void:
	for i in slots.size():
		_stop(i)


## Puts a slot's body at a spot (a test teleport: the safety net is told).
func _place(i: int, w: Vector3, yaw := 0.0) -> void:
	var a: RigActor = slots[i].actor
	a.global_position = w + Vector3(0, 0.03, 0)
	a.velocity = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.rotation.y = yaw
	a.face_yaw = yaw
	a.reset_physics_interpolation()
	b.teleported(a)
	slots[i].last_ok = a.global_position


## One physics frame, then the fall check for every slot. Returns the number of slots that fell this frame.
func _step() -> int:
	var r0: int = b.net.respawns
	await get_tree().physics_frame
	var n := 0
	var net_fired: bool = b.net.respawns > r0
	for i in slots.size():
		var a: RigActor = slots[i].actor
		var why: String = scene.out_of_world(a.global_position)
		if why == "" and net_fired and b.net.events.size() > 0 and String(b.net.events[-1]).contains("actor %d " % a.actor_id):
			why = "safety-net respawn (%s)" % b.net.last_reason
		if why == "":
			if a.is_on_floor():
				slots[i].last_ok = a.global_position
			continue
		n += 1
		falls += 1
		phase_falls[_phase] = int(phase_falls.get(_phase, 0)) + 1
		if int(phase_falls[_phase]) <= 8:
			log_line("    FALL (%s) slot %d at voxel %s: %s" % [_phase, slots[i].slot, _vox(a.global_position), why])
		_place(i, slots[i].last_ok)
	return n


func _vox(w: Vector3) -> Vector3:
	return (w / S - scene.OFF).round()


func _keep_up() -> void:
	# the sweep tests the floor, not the fight: a slot that took harm (the burning door) is topped up
	for e in slots:
		var a: RigActor = e.actor
		if a.vitals.hp < a.max_hp * 0.6 and not a.is_down():
			a.vitals.hp = a.max_hp


# ------------------------------------------------------------------ the reachable area (voxels)

## Standing heights in a column: solid under, HEAD voxels of air over the centre column and no solid in
## [y+4, y+HEAD) at the capsule's rim (4 voxels out). Skips heights above `top`.
func _stands_in(x: int, z: int) -> Array:
	var out := []
	var air := 0
	for y in range(DungeonBuilder.NY - 1, 0, -1):
		if scene.solid_v(Vector3i(x, y, z)):
			if air >= HEAD and _rim_clear(x, y + 1, z):
				out.append(y + 1)
			air = 0
		else:
			air += 1
	return out


func _rim_clear(x: int, y: int, z: int) -> bool:
	for d: Vector2i in [Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
		for yy in range(y + 4, y + HEAD, 3):
			if scene.solid_v(Vector3i(x + d.x, yy, z + d.y)):
				return false
	return true


## Flood from the spawn over GRID-spaced columns: a neighbour's stand is reachable if it is at most 9 voxels up
## (a jump) or any drop down, and the line between the two at waist height is clear of solid voxels.
## The stair rises about 14 voxels per 16 of going, more than a column step allows, so the flood could not climb it
## and never reached the balcony, the stair or the guest rooms (M2 verifier: highest stand y 68, deck y 108): it is
## seeded at the stair's top as well (phase 5 walks the stair itself).
func _flood() -> Array:
	var col := {}                        # Vector2i -> Array of stand y
	var seen := {}
	var q: Array = []
	for sp: Vector3 in [InnT.SPAWN_V, InnT.STAIR_TOP_V]:
		var start := Vector2i(int(sp.x) / GRID * GRID, int(sp.z) / GRID * GRID)
		var st: Array = _stands_at(col, start)
		var y0 := -1
		var best := 1 << 30
		for y: int in st:
			if absi(y - int(sp.y)) < best:
				best = absi(y - int(sp.y))
				y0 = y
		var s0 := Vector3i(start.x, y0, start.y)
		if y0 >= 0 and best <= 8 and not seen.has(s0):
			q.append(s0)
			seen[s0] = true
	var head := 0
	while head < q.size():
		var p: Vector3i = q[head]
		head += 1
		for d: Vector2i in [Vector2i(GRID, 0), Vector2i(-GRID, 0), Vector2i(0, GRID), Vector2i(0, -GRID)]:
			var c := Vector2i(p.x + d.x, p.z + d.y)
			if c.x < 0 or c.y < 0 or c.x >= DungeonBuilder.NX or c.y >= DungeonBuilder.NZ:
				continue
			for y: int in _stands_at(col, c):
				if y - p.y > 9 or p.y - y > 80:
					continue
				var n := Vector3i(c.x, y, c.y)
				if seen.has(n):
					continue
				if not _line_clear(p, n):
					continue
				seen[n] = true
				q.append(n)
	return q


func _stands_at(col: Dictionary, c: Vector2i) -> Array:
	if not col.has(c):
		col[c] = _stands_in(c.x, c.y)
	return col[c]


func _line_clear(a: Vector3i, c: Vector3i) -> bool:
	var y := maxi(a.y, c.y) + 12
	for k in range(1, GRID):
		var t := float(k) / GRID
		var x := int(lerpf(a.x, c.x, t))
		var z := int(lerpf(a.z, c.z, t))
		if scene.solid_v(Vector3i(x, y, z)) or scene.solid_v(Vector3i(x, y + 8, z)):
			return false
	return true


func _w(v: Vector3i) -> Vector3:
	return V(v.x + 0.5, v.y, v.z + 0.5)


## The physics agrees there is a floor at a voxel stand (a short ray down onto it).
func _floor_hit(w: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(w + Vector3(0, 3 * S, 0), w - Vector3(0, 3 * S, 0), 1)
	return not space.intersect_ray(q).is_empty()


# ------------------------------------------------------------------ the run

func _run() -> void:
	var t0 := Time.get_ticks_msec()
	b = scene.get("bubble")
	await frames(1)
	for s in 2:
		var p: Dictionary = b.join_player(s, ["Sweep A", "Sweep B"][s], ["a grey cloak", "a green hood"][s], scene._mat_voxel, scene._mat_glow)
		slots.append({slot = s, actor = p.actor, src = p.source, last_ok = (p.actor as RigActor).global_position})
	_net0 = b.net.respawns
	# ---- 0. hold (before the region collision is complete) ----
	_phase = "hold"
	var waited := 0
	while b._to_place.size() > 0 and waited < 600:
		await frames(1)
		waited += 1
	var stream: CollisionStreamT = scene.mview.stream if scene.mview.stream != null else null
	var h0 := _sum(b.held)
	var f0 := _sum(b.fenced)
	var hold_frames := 0
	var done_at := -1
	# slot 0 from the spawn; slot 1 from the balcony in front of the strongroom (only the region's collision holds
	# anyone up there: the dungeon's own collision is under the inn's ground floor, not under its gallery)
	var starts := [(slots[0].actor as RigActor).global_position, (slots[1].actor as RigActor).global_position]
	var sdh: Dictionary = scene.strong_door
	if not sdh.is_empty():
		var lo_h: Vector3i = sdh.cells_lo
		var hi_h: Vector3i = sdh.cells_hi
		var bal := _stand_near_v(Vector3((lo_h.x + hi_h.x) * 0.5, DungeonInn.DECK_Y, lo_h.z - 16))
		if bal != Vector3.INF:
			starts[1] = bal
	for dir in 8:
		for i in 2:
			_place(i, starts[i], 0.0)
		for f in 120:
			for i in 2:
				var yaw := (dir + i * 4) * TAU / 8.0 + PI          # PI: into the inn first
				_go(i, yaw, true)
				if f % 30 == 0:
					_send(i, &"jump")
			hold_frames += 1
			if done_at < 0 and (stream == null or stream.complete()):
				done_at = hold_frames
			await _step()
	_stop_all()
	var held := _sum(b.held) - h0
	var fen := _sum(b.fenced) - f0
	log_line("  0 hold: %d frames sprinting and jumping from the spawn (2 slots) before the region collision was complete (complete at frame %s): held %d frames, fenced %d frames; %d falls" % [
			hold_frames, str(done_at) if done_at >= 0 else "never", held, fen, int(phase_falls.get("hold", 0))])
	result.hold = {frames = hold_frames, held = held, fenced = fen, falls = int(phase_falls.get("hold", 0)), complete_at = done_at}
	while stream != null and not stream.complete() and waited < 60 * 120:
		await frames(1)
		waited += 1
	await frames(5)

	# ---- reachable area ----
	var tf := Time.get_ticks_msec()
	var reach := _flood()
	var r0v: Vector3i = reach[0]
	_park = V(r0v.x + 0.5, r0v.y, r0v.z + 0.5)
	for v: Vector3i in reach:
		stands.append(_w(v))
	var bbox := AABB(stands[0], Vector3.ZERO)
	for w: Vector3 in stands:
		bbox = bbox.expand(w)
	log_line("INN FALL SWEEP: %d reachable standing spots on a %d-voxel grid (flood from the spawn and the stair top, %d ms), box %s..%s voxels; controls %s" % [
		stands.size(), GRID, Time.get_ticks_msec() - tf, _vox(bbox.position), _vox(bbox.end), _controls()])
	# the sweep must cover every floor: the inn floor, the stair, the balcony and the guest rooms behind it
	var lv := _levels(stands)
	log_line("  reach by level: %s" % lv)
	for k in ["floor", "stair", "balcony", "guest rooms"]:
		if int(lv.get(k, 0)) == 0:
			unreached += 1
			log_line("    UNREACHED: the flood has no standing spot on the %s" % k)

	var deck := DungeonInn.DECK_Y
	# ---- 1. coverage ----
	if _want("coverage"):
		_phase = "coverage"
		var surf := 0
		var miss := []
		for v: Vector3i in reach:
			for dz in range(0, GRID, 8):
				for dx in range(0, GRID, 8):
					var x := v.x + dx - GRID / 2
					var z := v.z + dz - GRID / 2
					for y: int in _stands_near(x, z, v.y):
						surf += 1
						if not _floor_hit(V(x + 0.5, y, z + 0.5)):
							miss.append(Vector3i(x, y, z))
		uncovered = miss.size()
		log_line("  1 coverage: %d drawn floor surfaces (every 8 voxels over the reachable area), %d without collision %s" % [surf, miss.size(), miss.slice(0, 6)])
		result.coverage = {surfaces = surf, missing = miss.size()}

	# ---- 2. grid ----
	if _want("grid"):
		_phase = "grid"
		var picks := []
		for k in range(0, stands.size()):
			var v := _vox(stands[k])
			if posmod(int(v.x), 32) < GRID and posmod(int(v.z), 32) < GRID:
				picks.append(stands[k])
		var half := (picks.size() + 1) / 2
		for k in half:
			for i in 2:
				var j := k + i * half
				if j < picks.size():
					_place(i, picks[j], 0.0)
			for f in 60:
				for i in 2:
					_go(i, float(k * 2 + i) * 2.39996, true)
					if f == 15:
						_send(i, &"jump")
				await _step()
			_stop_all()
		log_line("  2 grid: %d spots (2 slots at once), %d falls" % [picks.size(), int(phase_falls.get("grid", 0))])
		result.grid = {spots = picks.size(), falls = int(phase_falls.get("grid", 0))}

	# ---- 3. edges ----
	if _want("edges"):
		_phase = "edges"
		var runs := 0
		var edge_runs := []
		for x in range(DungeonInn.LO.x + 12, DungeonInn.HI.x - 8, 24):          # off the balcony's front edge (north)
			edge_runs.append([Vector3(x + 0.5, deck, DungeonInn.BALC_Z + 12), PI])
		for x in [184.5, 200.5, 216.5]:                                         # tunnel C into the inn and back out
			edge_runs.append([Vector3(x, DungeonBuilder.FY, 370), 0.0])
			edge_runs.append([Vector3(x, DungeonBuilder.FY, 398), PI])
		var sx := DungeonInn.STAIR_X
		for z in [480, 500, 520]:                                                # off the stair's sides
			var y := DungeonBuilder.FY + int((z - (DungeonInn.BALC_Z - 70)) / 7.0) * 6 + 6
			edge_runs.append([Vector3(sx + 13.5, y, z), PI / 2.0])
			edge_runs.append([Vector3(sx + 13.5, y, z), -PI / 2.0])
		for x: int in InnRooms.DOOR_X:                                           # the guest-room wing across the seam
			edge_runs.append([Vector3(x + 11.5, deck, DungeonInn.HI.z - 10), 0.0])
		for e: Array in edge_runs:
			var w: Vector3 = _stand_near_v(e[0])
			if w == Vector3.INF:
				continue
			runs += 1
			_place(runs % 2, w, e[1])
			for f in 150:
				_go(runs % 2, e[1], true)
				if f % 50 == 10:
					_send(runs % 2, &"jump")
				await _step()
			_stop_all()
		log_line("  3 edges: %d runs (balcony edge, tunnel C seam, stair sides, guest-room wing), %d falls" % [runs, int(phase_falls.get("edges", 0))])
		result.edges = {runs = runs, falls = int(phase_falls.get("edges", 0))}

	# ---- 4. drops ----
	if _want("drops"):
		_phase = "drops"
		var drops := 0
		var landed := 0
		# up to 24 spots on each floor of the inn (one stride over all spots used to skip the stair and the balcony)
		var by_level := {}
		for w: Vector3 in stands:
			var lvl := _level_of(w)
			if lvl == "other":
				continue
			if not by_level.has(lvl):
				by_level[lvl] = []
			by_level[lvl].append(w)
		var landed_on := {}
		for lvl: String in by_level:
			var spots: Array = by_level[lvl]
			for k in range(0, spots.size(), maxi(1, spots.size() / 24)):
				var w: Vector3 = spots[k]
				var up := _headroom(w)
				if up < 1.2:
					continue
				drops += 1
				var i := drops % 2
				_place(i, w + Vector3(0, minf(3.0, up - 1.8), 0))
				for f in 180:
					await _step()
					if (slots[i].actor as RigActor).is_on_floor():
						landed += 1
						landed_on[lvl] = int(landed_on.get(lvl, 0)) + 1
						break
		for lvl in ["floor", "stair", "balcony", "guest rooms"]:
			if int(landed_on.get(lvl, 0)) == 0:
				unreached += 1
				log_line("    UNREACHED: no drop landed on the %s" % lvl)
		log_line("  4 drops: %d drops of up to 3 m, %d landed %s, %d falls" % [drops, landed, landed_on, int(phase_falls.get("drops", 0))])
		result.drops = {drops = drops, landed = landed, landed_on = landed_on, falls = int(phase_falls.get("drops", 0))}

	# ---- 5. stairs ----
	if _want("stairs"):
		_phase = "stairs"
		var up_ok := 0
		var down_ok := 0
		var tries := 0
		var foot := V(DungeonInn.STAIR_X + 13.0, DungeonBuilder.FY, DungeonInn.BALC_Z - 82)
		var top_y: float = V(0, deck, 0).y
		for off in [-4.0, 0.0, 4.0]:
			for i in 2:
				tries += 1
				var a: RigActor = slots[i].actor
				var at: Vector3 = _stand_near_v(Vector3(DungeonInn.STAIR_X + 13.0 + off, DungeonBuilder.FY, DungeonInn.BALC_Z - 82))
				if at == Vector3.INF:
					at = foot
				_place(1 - i, _park, 0.0)        # (the other slot stood at the stair foot blocked the climb)
				_place(i, at, 0.0)
				var ok := false
				for f in 360:
					_go(i, 0.0, false)
					await _step()
					if a.global_position.y > top_y - 0.1 and (a.global_position / S - scene.OFF).z > DungeonInn.BALC_Z - 2:
						ok = true
						break
				_stop(i)
				if not ok:
					log_line("    STAIR not climbed: slot %d offset %+d stopped at voxel %s (%s)" % [i, off, _vox(a.global_position), _what_blocks(a, 0.0)])
				if ok:
					up_ok += 1
					for f in 360:
						_go(i, PI, false)
						await _step()
						if a.global_position.y < foot.y + 0.1 and (a.global_position / S - scene.OFF).z < DungeonInn.BALC_Z - 72:
							down_ok += 1
							break
					_stop(i)
		log_line("  5 stairs: walked (no jump) up the inn stair %d/%d and down %d/%d (lateral offsets -4, 0, +4 voxels), %d falls" % [up_ok, tries, down_ok, up_ok, int(phase_falls.get("stairs", 0))])
		result.stairs = {up = up_ok, down = down_ok, tries = tries, falls = int(phase_falls.get("stairs", 0))}

	# ---- 6. the burnt door ----
	if _want("door"):
		_phase = "door"
		await _door()

	# ---- 7. random ----
	if _want("random"):
		_phase = "random"
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var nframes := int(minutes * 60.0 * 60.0)
		var jumps := 0
		var steps0: int = 0
		var mantles0: int = 0
		for e in slots:
			steps0 += (e.actor as RigActor).ground_steps
			mantles0 += (e.actor as RigActor).air_steps
		var held0 := _sum(b.held)
		for f in nframes:
			for i in 2:
				var ff := f + i * 600
				if ff % 1200 == 0:
					_place(i, stands[rng.randi_range(0, stands.size() - 1)], rng.randf() * TAU)
				if ff % 45 == 0:
					_stop(i)
					_go(i, rng.randf() * TAU, rng.randf() < 0.6)
					if rng.randf() < 0.12:
						_send(i, &"crouch", {"on": true})
				if ff % 45 == 10 and rng.randf() < 0.6:
					_send(i, &"jump")
					jumps += 1
				if ff % 90 == 30 and rng.randf() < 0.3:
					var y := rng.randf() * TAU
					_send(i, &"dodge", {"dir": Vector3(sin(y), 0, cos(y))})
			if f % 120 == 0:
				_keep_up()
			await _step()
		_stop_all()
		var steps := -steps0
		var mantles := -mantles0
		var guards := 0
		for e in slots:
			steps += (e.actor as RigActor).ground_steps
			mantles += (e.actor as RigActor).air_steps
			guards += (e.actor as RigActor).fall_guards
		log_line("  7 random: %.1f min, 2 slots, seed %d, %d jumps, %d falls; step-ups %d, mantles %d, fall guards %d, held %d" % [
			minutes, seed_value, jumps, int(phase_falls.get("random", 0)), steps, mantles, guards, _sum(b.held) - held0])
		result.random = {minutes = minutes, jumps = jumps, falls = int(phase_falls.get("random", 0)), step_ups = steps, mantles = mantles}

	var respawns: int = b.net.respawns - _net0
	# the settle limits over the WHOLE run (the door phase's numbers above stop at its end: a fire still burning
	# after it, or a later phase's, settles on; the 12-11 recheck saw a 37 ms call after the door phase's check)
	var all_ts: Array = Array(b.settle_times)
	all_ts.sort()
	if not all_ts.is_empty():
		var p99_all := float(all_ts[mini(all_ts.size() - 1, int(all_ts.size() * 0.99))])
		var worst_all := float(all_ts[-1])
		settle_stats.run = {calls = all_ts.size(), p99 = snappedf(p99_all, 0.1), worst = snappedf(worst_all, 0.1)}
		log_line("  settle over the whole run: %d calls, p99 %.1f ms, worst %.1f ms (limits %.0f / %.0f)" % [all_ts.size(), p99_all, worst_all, SETTLE_P99_MS, SETTLE_WORST_MS])
		if slow_settle == 0 and (p99_all > SETTLE_P99_MS or worst_all > SETTLE_WORST_MS):
			slow_settle += 1
			log_line("    SLOW SETTLE (whole run)")
	var fails := falls + uncovered + blocked + floating + unreached + stubs + slow_settle
	result.falls = falls
	result.respawns = respawns
	result.held = _sum(b.held)
	result.fenced = _sum(b.fenced)
	result.unreached = unreached
	result.stubs = stubs
	result.slow_settle = slow_settle
	result.settle_stats = settle_stats
	log_line("INN FALL SWEEP: %s - %d falls %s; uncovered %d; unreached floors %d; door blocked %d; floating debris %d; hanging stubs %d; slow settle %d (settle passes, ms: %s); safety-net respawns %d; held frames %d; fenced frames %d; %.1f s wall" % [
		"PASS" if fails == 0 else "FAIL", falls, phase_falls, uncovered, unreached, blocked, floating, stubs, slow_settle, settle_stats, respawns, _sum(b.held), _sum(b.fenced), (Time.get_ticks_msec() - t0) / 1000.0])
	finished.emit(fails)
	if quit_when_done:
		get_tree().quit(1 if fails > 0 else 0)


## A walker that has not moved 2 cm in the last 20 frames hops (a player stopped by a rubble heap in the burnt
## doorway jumps it; M2 verifier: 1 of 6 crossings stood on the heap 9 voxels up). A phantom wall still blocks.
func _hop_if_stalled(i: int, last: Vector3) -> int:
	var ai: RigActor = slots[i].actor
	if ai.global_position.distance_to(last) < 0.02 and ai.is_on_floor():
		_send(i, &"jump")
		return 1
	return 0


## Which floor of the inn each spot is on: {floor, stair, balcony, guest rooms, other: count}.
func _levels(spots: Array) -> Dictionary:
	var out := {"floor": 0, "stair": 0, "balcony": 0, "guest rooms": 0, "other": 0}
	for w: Vector3 in spots:
		var k := _level_of(w)
		out[k] = int(out[k]) + 1
	return out


func _level_of(w: Vector3) -> String:
	var v := _vox(w)
	var deck := DungeonInn.DECK_Y
	if v.x < DungeonInn.LO.x or v.x >= DungeonInn.HI.x or v.z < DungeonInn.LO.z:
		return "other"
	if v.y >= deck - 2 and v.y <= deck + 8:
		return "guest rooms" if v.z >= DungeonInn.HI.z else ("balcony" if v.z >= DungeonInn.BALC_Z - 2 else "other")
	if v.y > DungeonBuilder.FY + 3 and v.x >= DungeonInn.STAIR_X and v.x < DungeonInn.STAIR_X + DungeonInn.STAIR_W and v.z >= DungeonInn.BALC_Z - 74 and v.z < DungeonInn.BALC_Z:
		return "stair"
	if v.y <= DungeonBuilder.FY + 3 and v.z < DungeonInn.HI.z:
		return "floor"
	return "other"


func _want(p: String) -> bool:
	return only.is_empty() or p in only


func _controls() -> String:
	var c := []
	for k in ["nocover", "nofence", "norebuild", "nonet", "slowbuild"]:
		if bool(scene.get("control_" + k)):
			c.append(k)
	return str(c)


func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


## Standing heights in a column at most 12 voxels from `near_y` (a partial scan).
func _stands_near(x: int, z: int, near_y: int) -> Array:
	var out := []
	var air := 0
	for y in range(mini(near_y + 12 + HEAD, DungeonBuilder.NY - 1), maxi(near_y - 14, 0), -1):
		if scene.solid_v(Vector3i(x, y, z)):
			if air >= HEAD and absi(y + 1 - near_y) <= 12 and _rim_clear(x, y + 1, z):
				out.append(y + 1)
			air = 0
		else:
			air += 1
	return out


## The reachable stand nearest a voxel point (world feet), or INF.
func _stand_near_v(v: Vector3) -> Vector3:
	for r in [0, 2, 4, 6, 8]:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			for y: int in _stands_in(int(v.x) + d.x, int(v.z) + d.y):
				if absi(y - int(v.y)) <= 8:
					return V(int(v.x) + d.x + 0.5, y, int(v.z) + d.y + 0.5)
	return Vector3.INF


func _headroom(w: Vector3) -> float:
	var v := _vox(w)
	var h := 0
	while h < 80 and not scene.solid_v(Vector3i(int(v.x), int(v.y) + h, int(v.z))):
		h += 1
	return h * S


# ------------------------------------------------------------------ 6. the burnt door

func _door() -> void:
	var sd: Dictionary = scene.strong_door
	if sd.is_empty():
		log_line("  6 door: no strongroom door")
		return
	var lo: Vector3i = sd.cells_lo
	var hi: Vector3i = sd.cells_hi
	var mx := (lo.x + hi.x) * 0.5
	var deck := DungeonInn.DECK_Y
	var stand := V(mx, deck, lo.z - 14)
	var back := V(mx - 56, deck, lo.z - 22)
	var opened := false
	var o: Dictionary = b.watch.openings[&"strongroom_door"]
	# what hangs unsupported round the door BEFORE the fire is content (pegged hats, a hung broom): not debris
	var box_lo: Vector3i = o.from - Vector3i(24, 2, 12)
	var box_hi: Vector3i = o.to + Vector3i(24, 30, 12)
	var before: Dictionary = b.region.unsupported_islands(box_lo, box_hi, 4096, true)
	# single cells left hanging (MatterRegion.hanging_stubs: air under, held by one face) in the M2 verifier's box
	var stub_lo: Vector3i = o.from - Vector3i(30, 2, 16)
	var stub_hi: Vector3i = o.to + Vector3i(30, 40, 16)
	var stubs_before := {}
	for c: Vector3i in b.region.hanging_stubs(stub_lo, stub_hi):
		stubs_before[c] = true
	var a: RigActor = slots[0].actor
	var t := 0.0
	var casts := 0
	var other := 1
	_place(other, V(mx - 70, deck, lo.z - 20), PI)
	while t < 150.0 and not o.open:
		var burning := int(_door_mats(o).get("fire", 0)) > 0
		if int(t * 2.0) % 6 == 0 and not burning and not a.is_down():
			var pt := _lowest_wood(o)
			if pt != Vector3.INF:
				_place(0, stand, 0.0)
				await frames(2)
				var to := pt - (a.global_position + Vector3(0, 1.5, 0))
				_send(0, &"look", {"yaw": atan2(to.x, to.z), "pitch": -atan2(to.y, Vector2(to.x, to.z).length())})
				b.magic.will_of(a.actor_id).cur = 74.0
				_send(0, &"cast", {"spell": "kindle", "point": pt})
				casts += 1
				await frames(45)
				_place(0, back, 0.0)
		for k in 30:
			await _step()
		_keep_up()
		t += 0.5
	opened = bool(o.open)
	# let it burn out (the regulars' bucket line helps): wait for no fire in or round the doorway
	var t2 := 0.0
	var m := Vector3i(6, 4, 3)
	while t2 < 120.0 and _fire_in(o.from - m, o.to + m) > 0:
		for k in 30:
			await _step()
		_keep_up()
		t2 += 0.5
	await frames(300)                     # the Bubble drops what the fire left hanging (its settle queue, every tick)
	# floating debris: solid islands near the doorway that nothing holds up (they must have fallen)
	# (embers still burning in mid-air come and go: a cell counts if it is still there, still hanging, 10 s later)
	var isl: Dictionary = b.region.unsupported_islands(box_lo, box_hi, 4096, true)
	var stubs_then := {}
	for c: Vector3i in b.region.hanging_stubs(stub_lo, stub_hi):
		stubs_then[c] = true
	await frames(600)
	var isl2: Dictionary = b.region.unsupported_islands(box_lo, box_hi, 4096, true)
	var new_cells := []
	for c: Vector3i in isl.list:
		if not before.list.has(c) and isl2.list.has(c):
			new_cells.append(c)
	floating = new_cells.size()
	# a stub counts if it is new since before the fire, was there 10 s ago too, and is not burning down now (a cell
	# beside a live flame is still being eaten; the settle passes keep running round a fire)
	var stub_cells := []
	for c: Vector3i in b.region.hanging_stubs(stub_lo, stub_hi):
		if not stubs_before.has(c) and stubs_then.has(c) and not _by_fire(c):
			stub_cells.append(c)
	stubs = stub_cells.size()
	for c: Vector3i in stub_cells.slice(0, 4):
		log_line("    STUB left hanging %s" % _cell_report(c))
	var ts: Array = Array(b.settle_times)
	ts.sort()
	if not ts.is_empty():
		settle_stats = {median = snappedf(ts[ts.size() / 2], 0.1), p99 = snappedf(ts[mini(ts.size() - 1, int(ts.size() * 0.99))], 0.1),
			worst = snappedf(ts[-1], 0.1), over_budget = ts.filter(func(v: float) -> bool: return v > SETTLE_BUDGET_MS).size(), passes = ts.size()}
		log_line("    settle passes: %s ms (over %.0f ms: %d), worst by kind %s" % [settle_stats, SETTLE_BUDGET_MS, settle_stats.over_budget, b.settle_ms_kind])
		var fire_s := float(b.settle_passes) / (30.0 if b.settle_q != null else 7.5)   # calls: every tick / every 4
		settle_stats.ms_per_s = snappedf(b.settle_total_us / 1000.0 / maxf(fire_s, 0.001), 0.1) if "settle_total_us" in b else 0.0
		if b.settle_q != null:
			settle_stats.queue = {dropped = b.settle_q.settled, stubs = b.settle_q.stubs_dropped, events = b.settle_q.events, floods = b.settle_q.floods, scanned = b.settle_q.scanned}
		log_line("    settle cost: %.1f ms of work per second of settling (%d calls); queue %s" % [settle_stats.ms_per_s, b.settle_passes, settle_stats.get("queue", "off (oldsettle)")])
		if b.settle_q != null:
			log_line("    settle queue backlog now %s; longest unit by kind (us) %s; calls over 10 ms: %d %s; slow layers %s" % [b.settle_q.backlog(), b.settle_q.unit_max, b.settle_slow.size(), b.settle_slow.slice(0, 6), b.settle_q.slow_layers])
		if float(settle_stats.p99) > SETTLE_P99_MS or float(settle_stats.worst) > SETTLE_WORST_MS:
			slow_settle += 1
			log_line("    SLOW SETTLE: 99th percentile %.1f ms (limit %.0f), worst %.1f ms (limit %.0f)" % [settle_stats.p99, SETTLE_P99_MS, settle_stats.worst, SETTLE_WORST_MS])
	# the collision under and through the doorway agrees with the voxels
	# (a player is what the collision follows: a slot walks up to the doorway first. Ash still settles after the
	# flames: a surface counts as uncovered only if it is still there, still a surface and still without collision
	# half a second later - the rebuild's allowed latency)
	var near_door := _stand_near_v(Vector3(mx, deck, lo.z - 16))
	_place(1, stand if near_door == Vector3.INF else near_door, 0.0)
	await frames(30)
	var cover_n := 0
	var missed := []
	for x in range(int(o.from.x) - 6, int(o.to.x) + 7, 2):
		for z in range(int(o.from.z) - 8, int(o.to.z) + 9, 2):
			var c := Vector3i(x, 0, z) + InnT.REGION_LO
			for y: int in _stands_near(c.x, c.z, deck):
				cover_n += 1
				if not _floor_hit(V(c.x + 0.5, y, c.z + 0.5)):
					missed.append(Vector3i(c.x, y, c.z))
	await frames(30)
	var cover_miss := 0
	for mc: Vector3i in missed:
		if (_stands_near(mc.x, mc.z, mc.y) as Array).has(mc.y) and not _floor_hit(V(mc.x + 0.5, mc.y, mc.z + 0.5)):
			cover_miss += 1
			log_line("    UNCOVERED (door) voxel surface %s" % mc)
	uncovered += cover_miss
	# each slot walks through the burnt doorway into the strongroom and back out, at three offsets
	var crossings := 0
	var tries := 0
	var hops := 0
	var dz_in: float = (hi.z + 10)
	var dz_out: float = (lo.z - 10)
	for off in [-3.0, 0.0, 3.0]:
		for i in 2:
			tries += 1
			var ai: RigActor = slots[i].actor
			var st := _stand_near_v(Vector3(mx + off, deck, lo.z - 16))
			if st == Vector3.INF:
				blocked += 1                      # no floor left before the doorway: not a pass
				log_line("    BLOCKED (door) slot %d offset %+d: no floor left in front of the doorway" % [i, off])
				continue
			if _park != Vector3.INF:
				_place(1 - i, _park, 0.0)
			_place(i, st, 0.0)
			var through := false
			var last := ai.global_position
			for f in 240:
				_go(i, 0.0, false)
				if f % 20 == 19:
					hops += _hop_if_stalled(i, last)
					last = ai.global_position
				await _step()
				if (ai.global_position / S - scene.OFF).z > dz_in:
					through = true
					break
			_stop(i)
			var back_out := false
			if through:
				last = ai.global_position
				for f in 240:
					_go(i, PI, false)
					if f % 20 == 19:
						hops += _hop_if_stalled(i, last)
						last = ai.global_position
					await _step()
					if (ai.global_position / S - scene.OFF).z < dz_out:
						back_out = true
						break
				_stop(i)
			if through and back_out:
				crossings += 1
			else:
				blocked += 1
				if blocked <= 4:
					log_line("    BLOCKED (door) slot %d offset %+d at voxel %s (through %s, back %s): %s" % [i, off, _vox(ai.global_position), through, back_out, _what_blocks(ai, 0.0 if not through else PI)])
	for fc: Vector3i in new_cells.slice(0, 4):
		log_line("    FLOATING %s" % _cell_report(fc))
	var mats := _door_mats(o)
	log_line("  6 door: opened %s after %.0f s (%d kindles), flames out after %.0f s more; doorway now %s; walked through and back %d/%d (blocked %d; %d hops over debris when stalled 1/3 s, as a player would); single cells left hanging %d (%d stubs dropped in all); floating debris cells near the door %d (left hanging by the fire; %d hung there before it) %s; doorway floor surfaces %d, %d without collision; debris dropped round the fire %d cells (worst settle pass %.1f ms of %d, by kind %s); %d falls" % [
		opened, t, casts, t2, mats, crossings, tries, blocked, hops, stubs, b.stubs_dropped, floating, int(before.cells), new_cells.slice(0, 6), cover_n, cover_miss, b.settled, b.settle_ms, b.settle_passes, b.settle_ms_kind, int(phase_falls.get("door", 0))])
	result.door = {opened = opened, open_s = t, out_s = t2, crossings = crossings, tries = tries, blocked = blocked, floating = floating,
		cover = cover_n, cover_missing = cover_miss, falls = int(phase_falls.get("door", 0)), hops = hops, stubs = stubs,
		settle_ms = b.settle_ms}


func _by_fire(c: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var m: int = b.region.sim.get_cell(c + d)
		if m != 0 and b.region.sim.get_material_name(m) == "fire":
			return true
	return false


func _fire_in(from: Vector3i, to: Vector3i) -> int:
	var n := 0
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1, 2):
			for z in range(from.z, to.z + 1):
				var m: int = b.region.sim.get_cell(Vector3i(x, y, z))
				if m != 0 and b.region.sim.get_material_name(m) == "fire":
					n += 1
	return n


## What stands in a body's way (diagnostics): the nearest regular, and what a ray at knee and chest height hits.
func _what_blocks(a: RigActor, yaw: float) -> String:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var out := []
	for h in [0.3, 1.0]:
		var from := a.global_position + Vector3(0, h, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 0.8, 1 | RigActor.ACTOR_LAYER)
		q.exclude = [a.get_rid()]
		var hit := space.intersect_ray(q)
		out.append("%.1f m: %s" % [h, "clear" if hit.is_empty() else "%s at %s" % [(hit.collider as Node).name, _vox(hit.position)]])
	# the floor ahead (top of the solid under feet+12, relative to the feet) across the capsule's width: a step taller
	# than the step-up (4) that the knee ray passes over shows here
	var v := _vox(a.global_position)
	var prof := []
	for k in range(0, 10, 2):
		var row := []
		for s in [-4, 0, 4]:
			var p: Vector3 = v + dir * (4 + k) + Vector3(dir.z, 0, -dir.x) * s
			var top := -99
			for y in range(int(v.y) + 12, int(v.y) - 6, -1):
				if scene.solid_v(Vector3i(int(p.x), y, int(p.z))):
					top = y + 1 - int(v.y)
					break
			row.append(top)
		prof.append(str(row))
	out.append("floor ahead +4..+12 (left, centre, right) %s" % " ".join(prof))
	var best := 99.0
	var who := ""
	for id in b.npcs:
		var n: RigActor = b.npcs[id]
		var d := n.global_position.distance_to(a.global_position)
		if n.is_present() and d < best:
			best = d
			who = b.store.first_name(id)
	out.append("nearest regular %s %.1f m" % [who, best])
	return ", ".join(out)


## A floating cell's material, its six neighbours, and the fire spots whose settle box holds it (diagnostics).
func _cell_report(c: Vector3i) -> String:
	var sim: MatterSim = b.region.sim
	var nb := []
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		nb.append(sim.get_material_name(sim.get_cell(c + d)))
	var boxes := 0
	for e: Array in b.burnt_spots:
		var d: Vector3i = (c - (e[0] as Vector3i)).abs()
		if d.x <= b.SETTLE_BOX.x and d.y <= b.SETTLE_BOX.y and d.z <= b.SETTLE_BOX.z:
			boxes += 1
	return "%s %s, neighbours %s, in %d of %d settle boxes" % [c, sim.get_material_name(sim.get_cell(c)), nb, boxes, b.burnt_spots.size()]


func _door_mats(o: Dictionary) -> Dictionary:
	var h := {}
	for x in range(o.from.x, o.to.x + 1):
		for y in range(o.from.y, o.to.y + 1):
			for z in range(o.from.z, o.to.z + 1):
				var m: int = b.region.sim.get_cell(Vector3i(x, y, z))
				var n: String = b.region.sim.get_material_name(m) if m != 0 else "air"
				h[n] = int(h.get(n, 0)) + 1
	return h


func _lowest_wood(o: Dictionary) -> Vector3:
	var mx := int((o.from.x + o.to.x) / 2)
	for y in range(o.from.y, o.to.y + 1):
		for dx in [0, -3, 3, -6, 6, -9, 9]:
			for z in range(o.from.z, o.to.z + 1):
				var c := Vector3i(mx + dx, y, z)
				var m: int = b.region.sim.get_cell(c)
				if m != 0 and b.region.sim.get_material_name(m) == "wood":
					return b.region.cell_to_world(Vector3(c) + Vector3(0.5, 0.5, -0.5))
	return Vector3.INF
