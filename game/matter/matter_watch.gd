class_name MatterWatch
extends RefCounted
## Turns matter changes that matter into Deeds and signals (SIM_CONTRACT §10.4), with no per-spell code:
##   - footprints (buildings, property): a 25 % condition bucket lost -> BuildingDamaged, attributed from
##     blame_histogram over the footprint (largest live slot = agent, the other live slots = instruments);
##   - openings (doors, shutters, gates, wall sections): when the doorway clears -> `route_opened` + the
##     unsupported fittings left hanging fall (MatterRegion.settle_unsupported);
##   - fires: hot spots from the sim's brick lights, clustered; first detection -> Arson (a live slot with an
##     actor) or Event FireStarted (environment); out -> FireOut event (and Extinguish via FireResponse).
## `step()` does at most one bounded piece of work per tick (see step), so the cost per tick is capped.

signal route_opened(name: StringName, opening: Dictionary)
signal route_closed(name: StringName, opening: Dictionary)
signal building_damaged(name: StringName, footprint: Dictionary)
signal fire_started(fire: Dictionary)
signal fire_out(fire: Dictionary)

const BUCKET := 0.25
const OPEN_CLEAR := 0.80          # share of the doorway that must be non-solid
const WINDOW_W := 7               # cells (0.44 m) wide ...
const WINDOW_H := 16              # ... by >= 1.0 m tall, starting ...
const STEP_ROWS := 8              # ... up to 0.5 m above the sill: a charred stub or a fallen strap is stepped over
const FIRE_MERGE_M := 3.0
const FIRE_MIN_W := 1.2           # ~2 burning cells in a brick

var region: MatterRegion
var deeds: MatterDeeds
var footprints: Dictionary = {}   # name -> {from, to, owner, base_solid, bucket, stride, settlement}
var openings: Dictionary = {}     # name -> {from, to, open, base_solid, owner}
var fires: Dictionary = {}        # fire id -> {id, pos, w, started, slots, agent, act, seen_by, out_ticks}
var fire_seq := 0
var _op_i := 0
var _fp_i := 0
var _fire_t := 0
var _arson_seen := {}
var _ahead := {}                  # prefetch(): the next footprint check's count, read ahead {tick, name, count}


func _init(p_region: MatterRegion, p_deeds: MatterDeeds) -> void:
	region = p_region
	deeds = p_deeds


## A building or property footprint (cell box). owner = Chronicle EntityId of the building/owner (target).
func watch_footprint(name: StringName, from_cell: Vector3i, to_cell: Vector3i, owner: int = 0, stride := 4) -> void:
	var c := region.count_box(from_cell, to_cell, stride)
	footprints[name] = {name = name, from = from_cell, to = to_cell, owner = owner, stride = stride,
		base_solid = int(c.solid), bucket = 0}


## A doorway (cell box covering the leaf). owner = whose door it is.
func watch_opening(name: StringName, from_cell: Vector3i, to_cell: Vector3i, owner: int = 0) -> void:
	var c := region.count_box(from_cell, to_cell, 1)
	# the sill: bottom rows that are solid across the whole box (floor, threshold) are not part of the gap
	var sill := 0
	for y in range(from_cell.y, to_cell.y + 1):
		var row := region.count_box(Vector3i(from_cell.x, y, from_cell.z), Vector3i(to_cell.x, y, to_cell.z))
		if int(row.solid) < int(row.total):
			break
		sill += 1
	openings[name] = {name = name, from = from_cell, to = to_cell, owner = owner, base_solid = int(c.solid),
		open = false, clear = 0.0, sill = sill}
	openings[name].open = has_window(openings[name])


## What the next step() does: "fires", "opening", "footprint" or "idle" (perf reports).
func next_work() -> String:
	var ft := _fire_t + 1
	if ft % 15 == 0:
		return "fires"
	if ft % 5 == 0 and not openings.is_empty():
		return "opening"
	if ft % 30 == 7 and not footprints.is_empty():
		return "footprint"
	return "idle"


## Bounded work per tick: fires every 15 ticks, one opening every 5, one footprint every 30.
func step() -> void:
	_fire_t += 1
	if _fire_t % 15 == 0:
		_scan_fires()
		return
	if _fire_t % 5 == 0 and not openings.is_empty():
		var keys := openings.keys()
		_op_i = (_op_i + 1) % keys.size()
		_check_opening(openings[keys[_op_i]])
		return
	if _fire_t % 30 == 7 and not footprints.is_empty():
		var keys := footprints.keys()
		_fp_i = (_fp_i + 1) % keys.size()
		_check_footprint(footprints[keys[_fp_i]])


## Reads ahead, from the sim as it stands now, what the next step() will read for a footprint check (the one costly
## read: a lattice count over the whole building). A host that steps the sim on a worker thread calls this on that
## worker right after the sim's step, while nothing else touches the sim; step() then uses the count when it is for the
## same tick and footprint, so the result is exactly what step() would have counted itself. Optional. `steps`: how many
## times the host will call step() before the sim moves again.
func prefetch(steps := 1) -> void:
	_ahead = {}
	var due := false
	for k in range(1, steps + 1):
		var ft := _fire_t + k
		due = due or (posmod(ft, 30) == 7 and not footprints.is_empty())       # (7 is no multiple of 5: nothing else is due then)
	if not due:
		return
	var keys := footprints.keys()
	var f: Dictionary = footprints[keys[(_fp_i + 1) % keys.size()]]
	if int(f.base_solid) > 0:
		_ahead = {tick = region.tick, name = f.name, count = region.count_box(f.from, f.to, f.stride)}


func _attribution(from_cell: Vector3i, to_cell: Vector3i) -> Dictionary:
	var h: PackedInt32Array = region.sim.blame_histogram(from_cell, to_cell)
	var ranked := []
	for s in range(BlameTable.FIRST, BlameTable.LAST + 1):
		if h[s] > 0:
			var r := region.blame.resolve(s)
			if int(r.actor) != 0:
				ranked.append([h[s], s, int(r.actor), r.act])
	ranked.sort()
	ranked.reverse()
	if ranked.is_empty():
		return {agent = 0, act = &"environment", instruments = []}
	var ins := []
	for e in ranked.slice(1):
		if not ins.has(e[2]) and int(e[2]) != int(ranked[0][2]):
			ins.append(e[2])
	return {agent = ranked[0][2], act = ranked[0][3], slot = ranked[0][1], instruments = ins}


func _check_footprint(f: Dictionary) -> void:
	if float(f.base_solid) <= 0:
		return
	var c: Dictionary = _ahead.count if (not _ahead.is_empty() and int(_ahead.tick) == region.tick and str(_ahead.name) == str(f.name)) \
		else region.count_box(f.from, f.to, f.stride)
	_ahead = {}
	var lost := 1.0 - float(c.solid) / float(f.base_solid)
	var bucket := int(floor(lost / BUCKET + 1e-6))
	if bucket > int(f.bucket):
		f.bucket = bucket
		f.lost = lost
		var at := _attribution(f.from, f.to)
		var centre := region.cell_to_world(Vector3((f.from as Vector3i) + (f.to as Vector3i)) * 0.5)
		deeds.emit(MatterDeeds.Kind.BUILDING_DAMAGED, at.act, at.agent, [f.owner], centre, lost, at.instruments,
			"Blame", 25.0)
		building_damaged.emit(f.name, f)


func _check_opening(o: Dictionary) -> void:
	var c := region.count_box(o.from, o.to, 1)
	var clear := 1.0 - float(c.solid) / maxf(1.0, float(c.total))
	o.clear = clear
	if clear >= OPEN_CLEAR * 0.75 and not bool(o.open):
		# most of the leaf is gone: fittings it held (straps, nails, a latch) fall before we judge the gap
		o.fallen = int(o.get("fallen", 0)) + region.settle_unsupported((o.from as Vector3i) - Vector3i(0, 0, 1), (o.to as Vector3i) + Vector3i(0, 0, 1))
	elif o.open:
		# after the gap opens the frame keeps burning: bits of leaf and frame left floating fall about once a second
		# (a margin around the opening, so a frame still tied into the wall stays put)
		o.settle_k = int(o.get("settle_k", 0)) + 1
		if int(o.settle_k) % 6 == 0:
			var m := Vector3i(3, 3, 1)
			o.fallen = int(o.get("fallen", 0)) + region.settle_unsupported((o.from as Vector3i) - m, (o.to as Vector3i) + m)
	var now_open := clear >= OPEN_CLEAR and has_window(o)
	if now_open and not bool(o.open):
		o.open = true
		var at := _attribution(o.from, o.to)
		o.agent = at.agent
		o.act = at.act
		route_opened.emit(o.name, o)
		if float(o.base_solid) > 0 and float(at.agent) != 0:
			deeds.emit(MatterDeeds.Kind.VANDALISM, at.act, at.agent, [o.owner],
				region.cell_to_world(Vector3((o.from as Vector3i) + (o.to as Vector3i)) * 0.5), clear, at.instruments, "Blame", 25.0)
	elif not now_open and o.open:
		o.open = false
		route_closed.emit(o.name, o)


## A person-sized gap through the opening: some x-run of WINDOW_W cells that is non-solid through the whole
## depth from some row within STEP_ROWS of the sill up to the top of the opening, at least WINDOW_H rows
## (powder such as ash and fallen fittings is walkable; a low stub can be stepped over).
func has_window(o: Dictionary) -> bool:
	var a: Vector3i = o.from
	var b: Vector3i = o.to
	var y0: int = a.y + int(o.get("sill", 0))
	for base in range(y0, y0 + STEP_ROWS + 1):
		if b.y - base + 1 < WINDOW_H:
			return false
		if _window_at(a, b, base):
			return true
	return false


func _window_at(a: Vector3i, b: Vector3i, base: int) -> bool:
	var run := 0
	for x in range(a.x, b.x + 1):
		var free := true
		for y in range(base, b.y + 1):
			for z in range(a.z, b.z + 1):
				var m: int = region.sim.get_cell(Vector3i(x, y, z))
				if m != 0 and region.phase_of[m] == MatterRegion.PHASE_SOLID:
					free = false
					break
			if not free:
				break
		run = run + 1 if free else 0
		if run >= WINDOW_W:
			return true
	return false


## Is a named opening passable now (the nav/minds owner asks this)?
func is_open(name: StringName) -> bool:
	return openings.has(name) and bool(openings[name].open)


func _scan_fires() -> void:
	var spots := region.hot_spots(64)
	var seen := {}
	for s: Dictionary in spots:
		if float(s.w) < FIRE_MIN_W:
			continue
		var col: Color = s.color
		if col.r < 0.8 or col.b > 0.6:    # hot glow / flame colours only (not ice-blue arcs or emissive motes)
			continue
		var fid := -1
		for id: int in fires:
			if (fires[id].pos as Vector3).distance_to(s.pos) <= FIRE_MERGE_M:
				fid = id
				break
		if fid < 0:
			fire_seq += 1
			fid = fire_seq
			var c: Vector3i = s.cell
			var at := _attribution(c - Vector3i(8, 8, 8), c + Vector3i(8, 8, 8))
			fires[fid] = {id = fid, pos = s.pos, w = 0.0, started = region.tick, agent = at.agent, act = at.act,
				instruments = at.instruments, out_ticks = 0, detected = false, fought_by = {}}
			fire_started.emit(fires[fid])
		var f: Dictionary = fires[fid]
		if not seen.has(fid):
			f.w = 0.0
			seen[fid] = s
		elif float(s.w) > float((seen[fid] as Dictionary).w):
			seen[fid] = s
		f.w = float(f.w) + float(s.w)
		f.out_ticks = 0
	# A fire is where it burns now (its strongest spot this scan), not where it was first seen: it moves as it
	# spreads, and the bucket crew (FireResponse) throws at `pos`.
	for id: int in seen:
		fires[id].pos = (seen[id] as Dictionary).pos
	for id: int in fires.keys():
		if not seen.has(id):
			fires[id].out_ticks = int(fires[id].out_ticks) + 1
			if float(fires[id].out_ticks) >= 4:      # two seconds dark
				var f: Dictionary = fires[id]
				fires.erase(id)
				deeds.emit_event(&"FireOut", f.pos, {fire = id, fought_by = f.fought_by.keys()})
				fire_out.emit(f)


## A resident noticed a fire (FireResponse calls this): the first detection emits Arson or FireStarted.
func detect_fire(fire_id: int, by_actor: int) -> void:
	var f: Dictionary = fires.get(fire_id, {})
	if f.is_empty() or f.detected:
		return
	f.detected = true
	f.detected_by = by_actor
	var key := "%d:%s" % [int(f.agent), f.act]
	if int(f.agent) != 0 and _arson_seen.has(key):
		return                       # one Arson per act; more fire from the same cast is the same deed
	_arson_seen[key] = true
	if int(f.agent) != 0:
		deeds.emit(MatterDeeds.Kind.ARSON, f.act, int(f.agent), [], f.pos, f.w, f.instruments, "Blame", 30.0)
	else:
		deeds.emit_event(&"FireStarted", f.pos, {fire = fire_id, detected_by = by_actor})


func nearest_fire(p: Vector3, radius_m := 1e9) -> Dictionary:
	var best := {}
	var bd := radius_m
	for id: int in fires:
		var d := (fires[id].pos as Vector3).distance_to(p)
		if d <= bd:
			bd = d
			best = fires[id]
	return best
