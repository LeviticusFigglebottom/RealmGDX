class_name MatterRegion
extends RefCounted
## A local MatterSim region (the Bubble's matter layer, SIM_CONTRACT §1.3): a box of world voxels at 1/16 m
## simulated by the native MatterSim, coupled to its own VoxelVolume target (set_target), so every cell change
## lands in the volume and marks a chunk dirty; MatterView remeshes them under a per-tick budget
## (take_dirty_chunks_budget, M1 V10).
##
## Coordinates: "cell" = local MatterSim cell (Vector3i, 0..size-1); "world voxel" = origin + cell; "world" =
## metres, (world voxel + voxel_offset) * voxel_m (slice.gd's vpos convention: OFF voxels, S metres).
##
## Authority: runs on the host only (MULTIPLAYER_READY rule 4). Every op is made under a blame slot
## (`begin_act` -> BlameTable), so each changed cell traces back to an actor (SIM_CONTRACT §10.3).
## Focus set: `set_focus_points` takes every player's position (rule 5); bricks near any of them step.

signal ticked(stats: Dictionary)

const PHASE_SOLID := 0
const PHASE_POWDER := 1
const PHASE_LIQUID := 2
const PHASE_GAS := 3

var sim: Object = null                 # MatterSim
var volume: VoxelVolume = null         # local target volume (size = sim size)
var pal: VoxelPalette = null
var registry: MatterRegistry = null
var blame: BlameTable = null
var ids: Dictionary = {}               # material name -> id
var phase_of := PackedByteArray()      # material id -> phase
## P1 perf (round eight): count_box through MatterSim.count_box_phases when the extension has it (false: GDScript).
var native_count := false
const GROUND := ["stone", "dirt"]       # settle_unsupported(ground_holds): these hold what touches them
var _ground := PackedByteArray()        # material id -> 1 if GROUND
var electric_of := PackedFloat32Array()
var fuel_of := PackedFloat32Array()
var size := Vector3i.ZERO
var origin := Vector3i.ZERO            # world voxel of cell (0,0,0)
var voxel_m := 1.0 / 16.0
var voxel_offset := Vector3.ZERO       # slice.gd OFF
var chunk := 32
var step_hz := 30.0
var remesh_budget := 3                 # dirty voxel chunks per tick (M1 V10)
var focus_radius_m := 24.0             # perf.matter_radius_m
var census_every := 30                 # ticks (1 real second at 30 Hz)
var tick := 0
var _census_t := 0
## Timings of the last ticks, ms: {sim, census, total}. Ring of `timing_keep`.
var timings: Array[Dictionary] = []
var timing_keep := 600
var _carved_from: VoxelVolume = null


## Builds the region from a box of a world volume (copied; with `carve` the box is cleared in the world
## volume so the region's own meshes replace it while active; `deactivate()` writes it back).
func create_from_volume(world: VoxelVolume, p_pal: VoxelPalette, box_origin: Vector3i, box_size: Vector3i,
		p_registry: MatterRegistry = null, carve := false) -> void:
	var ws := world.get_size()
	box_origin = box_origin.clamp(Vector3i.ZERO, ws - Vector3i.ONE)
	box_size = box_size.min(ws - box_origin)
	var data := world.get_data()
	var buf := PackedByteArray()
	buf.resize(box_size.x * box_size.y * box_size.z)
	var i := 0
	for y in box_size.y:
		for z in box_size.z:
			var base := ws.x * ((box_origin.z + z) + ws.z * (box_origin.y + y)) + box_origin.x
			var row := data.slice(base, base + box_size.x)
			for k in box_size.x:
				buf[i + k] = row[k]
			i += box_size.x
	data = PackedByteArray()
	var vol := VoxelVolume.new()
	vol.create(box_size)
	p_pal.apply_to(vol)
	vol.set_data(buf)
	origin = box_origin
	create_from_local(vol, p_pal, p_registry)
	if carve:
		world.fill_box(box_origin, box_origin + box_size - Vector3i.ONE, 0)
		_carved_from = world


## Builds the region around an already-filled local volume (tests, set pieces). `origin` stays as set.
func create_from_local(vol: VoxelVolume, p_pal: VoxelPalette, p_registry: MatterRegistry = null) -> void:
	volume = vol
	pal = p_pal
	size = vol.get_size()
	registry = p_registry if is_instance_valid(p_registry) else MatterRegistry.new().load_all()
	sim = ClassDB.instantiate("MatterSim")
	sim.create(size, voxel_m)
	sim.set_ambient(15.0)
	ids = registry.define_into(sim, pal, volume)
	var n: int = sim.get_material_count()
	phase_of.resize(n)
	native_count = sim.has_method(&"count_box_phases")
	_ground.resize(n)
	electric_of.resize(n)
	fuel_of.resize(n)
	for id in n:
		var d: Dictionary = sim.get_material(id)
		phase_of[id] = ["solid", "powder", "liquid", "gas"].find(String(d.get("phase", "solid")))
		_ground[id] = 1 if GROUND.has(sim.get_material_name(id)) else 0
		electric_of[id] = float(d.get("electric", 0.0))
		fuel_of[id] = float(d.get("fuel", 0.0))
	sim.import_volume(volume, registry.palette_map(pal, ids))
	sim.set_target(volume, chunk)
	sim.set_step_rate(step_hz)
	blame = BlameTable.new(sim)
	set_focus_points([cell_to_world(Vector3(size) * 0.5)])


func set_ambient(celsius: float) -> void:
	sim.set_ambient(celsius)


## Writes the region's voxels back into the world volume it was carved from (run-length columns).
func deactivate() -> void:
	if _carved_from == null:
		return
	write_back(_carved_from)
	_carved_from = null


func write_back(world: VoxelVolume) -> void:
	for z in size.z:
		for x in size.x:
			var y := 0
			while y < size.y:
				var v := volume.get_voxel(x, y, z)
				var y1 := y
				while y1 + 1 < size.y and volume.get_voxel(x, y1 + 1, z) == v:
					y1 += 1
				world.fill_column(origin.x + x, origin.z + z, origin.y + y, origin.y + y1, v)
				y = y1 + 1


## Runs `n` ticks with every brick in focus (after import everything is awake and settles).
func settle(n: int) -> void:
	var keep: PackedVector3Array = sim.get_focus_points()
	sim.set_focus(Vector3(size) * 0.5, 1e6)
	var ms: MatterSim = sim                  # by its type: op_lint would follow the bare name into the walked valley's caster
	for k in n:
		ms.step_once()
	sim.take_dirty_chunks()
	sim.take_fluid_chunks()
	sim.set_focus_points(keep, focus_radius_m / voxel_m)


# ------------------------------------------------------------------ coordinates

func world_to_cell(p: Vector3) -> Vector3:
	return p / voxel_m - voxel_offset - Vector3(origin)


func cell_of(p: Vector3) -> Vector3i:
	return Vector3i(world_to_cell(p).floor())


func cell_to_world(c: Vector3) -> Vector3:
	return (c + Vector3(origin) + voxel_offset) * voxel_m


func inside_cell(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < size.x and c.y < size.y and c.z < size.z


func inside_world(p: Vector3) -> bool:
	return inside_cell(cell_of(p))


## N focus points (one per player slot, MULTIPLAYER_READY rule 5), world metres.
func set_focus_points(points: Array, radius_m: float = -1.0) -> void:
	if radius_m > 0.0:
		focus_radius_m = radius_m
	var cells := PackedVector3Array()
	for p: Vector3 in points:
		cells.append(world_to_cell(p))
	sim.set_focus_points(cells, focus_radius_m / voxel_m)


# ------------------------------------------------------------------ attributed ops

## Acquires a blame slot for an act (a cast, a torch, a bucket). Use it for every op of the act.
func begin_act(actor_id: int, act: StringName, event: int = 0) -> int:
	return blame.acquire(actor_id, act, tick, event)


func paint(slot: int, center: Vector3, radius_cells: float, material: String, replace_solids := false, fixed := false) -> int:
	var m := int(ids.get(material, -1))
	if m <= 0:   # magic never paints air (MAGIC.md §4: painting air erases walls)
		return 0
	sim.set_op_blame(slot)
	sim.paint(world_to_cell(center), radius_cells, m, replace_solids, fixed)
	sim.set_op_blame(0)
	return int(4.18879 * radius_cells * radius_cells * radius_cells)


func paint_box(slot: int, from_cell: Vector3i, to_cell: Vector3i, material: String, fixed := true) -> int:
	var m := int(ids.get(material, -1))
	if m <= 0:
		return 0
	sim.set_op_blame(slot)
	sim.paint_box(from_cell, to_cell, m, fixed)
	sim.set_op_blame(0)
	var d := (to_cell - from_cell).abs() + Vector3i.ONE
	return d.x * d.y * d.z


func add_heat(slot: int, center: Vector3, radius_cells: float, degrees: float) -> int:
	sim.set_op_blame(slot)
	sim.add_heat(world_to_cell(center), radius_cells, degrees)
	sim.set_op_blame(0)
	return int(4.18879 * radius_cells * radius_cells * radius_cells)


func discharge(slot: int, center: Vector3, power: float, seconds: float) -> int:
	sim.set_op_blame(slot)
	sim.discharge(world_to_cell(center), power, seconds)
	sim.set_op_blame(0)
	return int(power * 16.0)   # MAGIC.md §13.1 estimate


# ------------------------------------------------------------------ stepping

## Advances the sim by real `delta` (fixed 30 Hz inside MatterSim; at most 2 ticks per call). Returns ticks run.
func step(delta: float) -> int:
	var t0 := Time.get_ticks_usec()
	var n: int = sim.step(delta)
	var t1 := Time.get_ticks_usec()
	var census_us := 0
	if n > 0:
		tick += n
		_census_t += n
		if _census_t >= census_every:
			_census_t = 0
			var tc := Time.get_ticks_usec()
			census()
			census_us = Time.get_ticks_usec() - tc
		var st: Dictionary = sim.get_stats()
		var rec := {sim = (t1 - t0) / 1000.0, census = census_us / 1000.0, awake = st.awake_bricks,
			stepped = st.stepped_bricks, energized = st.energized}
		timings.append(rec)
		if timings.size() > timing_keep:
			timings.pop_front()
		ticked.emit(rec)
	return n


## One tick regardless of real time (tests, fixed-step hosts).
func step_once() -> void:
	var t0 := Time.get_ticks_usec()
	(sim as MatterSim).step_once()
	tick += 1
	var t1 := Time.get_ticks_usec()
	_census_t += 1
	var census_us := 0
	if _census_t >= census_every:
		_census_t = 0
		census()
		census_us = Time.get_ticks_usec() - t1
	var st: Dictionary = sim.get_stats()
	var rec := {sim = (t1 - t0) / 1000.0, census = census_us / 1000.0, awake = st.awake_bricks,
		stepped = st.stepped_bricks, energized = st.energized}
	timings.append(rec)
	if timings.size() > timing_keep:
		timings.pop_front()
	ticked.emit(rec)


func census() -> void:
	blame.census(sim.blame_histogram(Vector3i.ZERO, size - Vector3i.ONE))


## Dirty voxel chunks for this tick, at most `remesh_budget`, half nearest to `near_world`.
func take_remesh(near_world: Vector3) -> PackedInt32Array:
	return sim.take_dirty_chunks_budget(remesh_budget, world_to_cell(near_world))


## Time-budgeted remesh pump (the degrade ladder's "remesh is the main cost", MAGIC.md §9): rebuilds dirty
## voxel chunks one at a time (nearest-first half, rotating scan, take_dirty_chunks_budget(1, near)) until
## `remesh_ms` is spent (at least one), then fluid chunks nearest-first until `fluid_ms`. Chunks not reached stay
## pending for the next tick (voxel: still dirty in the sim; fluid: kept here). Callbacks receive
## (chunk_index, Rect2i cells). Returns {voxel, fluid, voxel_backlog, fluid_backlog, ms}.
var remesh_ms := 8.0
var fluid_ms := 5.0
var _fluid_pending := {}
var _voxel_ema := 4.0
var _fluid_ema := 1.0


func pump_remesh(near_world: Vector3, voxel_cb: Callable, fluid_cb: Callable) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var near := world_to_cell(near_world)
	var nv := 0
	while true:
		# stop before a chunk that would not fit (EMA of the per-chunk cost), but always do one
		if nv > 0 and (Time.get_ticks_usec() - t0) / 1000.0 + _voxel_ema > remesh_ms:
			break
		var one: PackedInt32Array = sim.take_dirty_chunks_budget(1, near)
		if one.is_empty():
			break
		var tc := Time.get_ticks_usec()
		voxel_cb.call(one[0], chunk_rect(one[0]))
		_voxel_ema = lerpf(_voxel_ema, (Time.get_ticks_usec() - tc) / 1000.0, 0.2)
		nv += 1
	var t1 := Time.get_ticks_usec()
	for c: int in sim.take_fluid_chunks():
		_fluid_pending[c] = true
	var nf := 0
	if not _fluid_pending.is_empty():
		var order := []
		for c: int in _fluid_pending:
			var rc := chunk_rect(c)
			order.append([Vector2(rc.get_center()).distance_squared_to(Vector2(near.x, near.z)), c])
		order.sort()
		for e in order:
			if nf > 0 and (Time.get_ticks_usec() - t1) / 1000.0 + _fluid_ema > fluid_ms:
				break
			_fluid_pending.erase(e[1])
			var tc := Time.get_ticks_usec()
			fluid_cb.call(e[1], chunk_rect(e[1]))
			_fluid_ema = lerpf(_fluid_ema, (Time.get_ticks_usec() - tc) / 1000.0, 0.2)
			nf += 1
	var t2 := Time.get_ticks_usec()
	return {voxel = nv, fluid = nf, voxel_backlog = sim.get_dirty_chunk_count(), fluid_backlog = _fluid_pending.size(),
		voxel_ms = (t1 - t0) / 1000.0, fluid_ms = (t2 - t1) / 1000.0, ms = (t2 - t0) / 1000.0}


## Chunk index (as take_dirty_chunks*/take_fluid_chunks return) -> its x/z cell rect.
func chunk_rect(c: int) -> Rect2i:
	var g: Vector2i = sim.get_chunk_grid()
	return Rect2i((c % g.x) * chunk, (c / g.x) * chunk, chunk, chunk)


# ------------------------------------------------------------------ queries

func material_at(p: Vector3) -> String:
	var c := cell_of(p)
	return sim.get_material_name(sim.get_cell(c)) if inside_cell(c) else ""


func blame_at(p: Vector3) -> Dictionary:
	return blame.resolve(sim.get_blame(cell_of(p)))


## sample() around a world point (radius in metres; MatterSim samples the cube).
func sample_world(p: Vector3, radius_m: float) -> Dictionary:
	return sim.sample(world_to_cell(p), radius_m / voxel_m)


## The strongest cell of a field in a cube around a world point, on a lattice of `stride` cells:
## field = "charge" | "temperature" | "liquid" (any liquid cell). Returns {cell, value, slot} or {}.
func scan(p: Vector3, radius_m: float, field: String, stride := 2) -> Dictionary:
	var c := world_to_cell(p)
	var r := int(ceil(radius_m / voxel_m))
	var best := {}
	var bv := -1e30
	var bb := -1e30
	var blamed := Vector3i(-1, -1, -1)
	for y in range(-r, r + 1, stride):
		for z in range(-r, r + 1, stride):
			for x in range(-r, r + 1, stride):
				var q := Vector3i(int(c.x) + x, int(c.y) + y, int(c.z) + z)
				if not inside_cell(q):
					continue
				var v := 0.0
				match field:
					"charge":
						v = sim.get_charge(q)
						if v <= 0.0:
							continue
					"temperature":
						v = sim.get_temperature(q)
					"liquid":
						var m: int = sim.get_cell(q)
						if phase_of[m] != PHASE_LIQUID:
							continue
						v = 1.0 + (1.0 if float(sim.get_blame(q)) != 0 else 0.0)
				if v > bv:
					bv = v
					best = {cell = q, value = v}
				if v > bb and float(v) > 0.0 and float(sim.get_blame(q)) != 0:
					bb = v
					blamed = q
	if not best.is_empty():
		best.slot = sim.get_blame(best.cell)
		best.material = sim.get_material_name(sim.get_cell(best.cell))
		# heat and charge spread to unstamped neighbours by conduction: the hottest/most charged STAMPED cell
		# nearby is the cause when the very hottest one carries no blame
		if float(best.slot) == 0 and blamed != Vector3i(-1, -1, -1):
			best.slot = sim.get_blame(blamed)
			best.blamed_value = bb
	return best


## Counts phases in a cell box on a lattice: {solid, powder, liquid, gas, air, total, burning}.
func count_box(from_cell: Vector3i, to_cell: Vector3i, stride := 1) -> Dictionary:
	if native_count:
		# P1 perf (round eight): the same lattice and buckets in native code (MatterSim.count_box_phases)
		var c: PackedInt32Array = sim.count_box_phases(from_cell, to_cell, stride)
		return {solid = c[0], powder = c[1], liquid = c[2], gas = c[3], air = c[4], total = c[5]}
	var a := from_cell.min(to_cell).max(Vector3i.ZERO)
	var b := from_cell.max(to_cell).min(size - Vector3i.ONE)
	var out := {solid = 0, powder = 0, liquid = 0, gas = 0, air = 0, total = 0}
	for y in range(a.y, b.y + 1, stride):
		for z in range(a.z, b.z + 1, stride):
			for x in range(a.x, b.x + 1, stride):
				var m: int = sim.get_cell(Vector3i(x, y, z))
				out.total = int(out.total) + 1
				if m == 0:
					out.air = int(out.air) + 1
				else:
					var which: int = phase_of[m]
					if which == PHASE_SOLID: out.solid = int(out.solid) + 1
					elif which == PHASE_POWDER: out.powder = int(out.powder) + 1
					elif which == PHASE_LIQUID: out.liquid = int(out.liquid) + 1
					else: out.gas = int(out.gas) + 1
	return out


## Unsupported solid islands inside a box fall: a 6-connected component of solid cells in the box that
## touches no solid cell outside the box is converted to its debris powder (base_materials.json `debris`),
## keeping its blame. Generic for doors, shutters, beams and fittings whose holder burned or rotted away.
## Returns the number of cells converted.
func settle_unsupported(from_cell: Vector3i, to_cell: Vector3i, max_island := 4096, ground_holds := false) -> int:
	var a := from_cell.min(to_cell).max(Vector3i.ZERO)
	var b := from_cell.max(to_cell).min(size - Vector3i.ONE)
	var dims := b - a + Vector3i.ONE
	var seen := PackedByteArray()
	seen.resize(dims.x * dims.y * dims.z)
	var n6 := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	var converted := 0
	for y in dims.y:
		for z in dims.z:
			for x in dims.x:
				var li := (y * dims.z + z) * dims.x + x
				if seen[li]:
					continue
				var c := a + Vector3i(x, y, z)
				var m: int = sim.get_cell(c)
				if m == 0 or phase_of[m] != PHASE_SOLID or (ground_holds and _ground[m]):
					continue
				# flood the component
				var comp: Array[Vector3i] = [c]
				seen[li] = 1
				var head := 0
				var supported := false
				while head < comp.size():
					var p: Vector3i = comp[head]
					head += 1
					for d: Vector3i in n6:
						var q: Vector3i = p + d
						if not inside_cell(q):
							supported = true      # the sim boundary counts as ground
							continue
						var qm: int = sim.get_cell(q)
						if qm == 0 or phase_of[qm] != PHASE_SOLID:
							continue
						if ground_holds and _ground[qm]:
							supported = true      # rock and earth hold whatever touches them (and are not flooded)
							break
						var lq := q - a
						if lq.x < 0 or lq.y < 0 or lq.z < 0 or lq.x >= dims.x or lq.y >= dims.y or lq.z >= dims.z:
							supported = true      # a solid outside the box holds it
							continue
						var lqi := (lq.y * dims.z + lq.z) * dims.x + lq.x
						if seen[lqi] == 2:
							supported = true      # joins a component already found held up
							continue
						if seen[lqi]:
							continue
						seen[lqi] = 1
						comp.append(q)
					if comp.size() > max_island:
						supported = true
					if supported:
						break                     # held: the rest of it is marked held through the cells seen here
				if supported:
					# Mark it held. Before, a big component stopped at max_island left its unflooded rest unseen; a
					# later start there met only "seen" cells, found no support and dropped a sound balcony deck as
					# debris (the fall sweep's burnt door: the deck under the doorway vanished).
					for p2: Vector3i in comp:
						var l2 := p2 - a
						seen[(l2.y * dims.z + l2.z) * dims.x + l2.x] = 2
					continue
				for p: Vector3i in comp:
					var pm: int = sim.get_cell(p)
					var into := _debris_for(pm)
					if into <= 0:
						continue
					sim.set_op_blame(sim.get_blame(p))
					sim.set_cell(p, into, false)
					converted += 1
				sim.set_op_blame(0)
	return converted


## Single cells left hanging inside a box: a solid cell (not rock or earth with `ground_holds`) with nothing solid
## under it and at most one solid cell among its other five neighbours: a charred stud end or a lath glued to a wall
## by one face. settle_unsupported keeps them (they touch something that holds), so a fire left them hanging in the
## air by the burnt doorway (M2 verifier, captures 10/12). Returns the cells; `drop_cells` turns them to debris.
func hanging_stubs(from_cell: Vector3i, to_cell: Vector3i, ground_holds := true) -> Array[Vector3i]:
	var a := from_cell.min(to_cell).max(Vector3i.ZERO)
	var b := from_cell.max(to_cell).min(size - Vector3i.ONE)
	var out: Array[Vector3i] = []
	var n5 := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1), Vector3i(0, 1, 0)]
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				var c := Vector3i(x, y, z)
				var m: int = sim.get_cell(c)
				if m == 0 or phase_of[m] != PHASE_SOLID or (ground_holds and _ground[m]):
					continue
				var under := c + Vector3i(0, -1, 0)
				if not inside_cell(under):
					continue
				var u: int = sim.get_cell(under)
				if u != 0 and phase_of[u] == PHASE_SOLID:
					continue
				var held := 0
				for d: Vector3i in n5:
					var q := c + d
					if not inside_cell(q):
						held += 2
						break
					var qm: int = sim.get_cell(q)
					if qm != 0 and phase_of[qm] == PHASE_SOLID:
						held += 1
						if held > 1:
							break
				if held <= 1:
					out.append(c)
	return out


## Turns cells to their debris powder (keeping their blame). Returns how many changed.
func drop_cells(cells: Array) -> int:
	var n := 0
	for c: Vector3i in cells:
		var m: int = sim.get_cell(c)
		if m == 0 or phase_of[m] != PHASE_SOLID:
			continue
		var into := _debris_for(m)
		if into <= 0:
			continue
		sim.set_op_blame(sim.get_blame(c))
		sim.set_cell(c, into, false)
		n += 1
	sim.set_op_blame(0)
	return n


## Dry run of settle_unsupported (tests, diagnostics): the solid islands inside a box that nothing holds up.
## Returns {cells, islands, sample: [[cell, material, size], ...] (up to 6), list: {cell: true} (with collect)}.
func unsupported_islands(from_cell: Vector3i, to_cell: Vector3i, max_island := 4096, collect := false) -> Dictionary:
	var a := from_cell.min(to_cell).max(Vector3i.ZERO)
	var b := from_cell.max(to_cell).min(size - Vector3i.ONE)
	var dims := b - a + Vector3i.ONE
	var seen := PackedByteArray()
	seen.resize(dims.x * dims.y * dims.z)
	var n6 := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]
	var out := {cells = 0, islands = 0, sample = [], list = {}}
	for y in dims.y:
		for z in dims.z:
			for x in dims.x:
				var li := (y * dims.z + z) * dims.x + x
				if seen[li]:
					continue
				var c := a + Vector3i(x, y, z)
				var m: int = sim.get_cell(c)
				if m == 0 or phase_of[m] != PHASE_SOLID:
					continue
				var comp: Array[Vector3i] = [c]
				seen[li] = 1
				var head := 0
				var supported := false
				while head < comp.size() and not supported:
					var p: Vector3i = comp[head]
					head += 1
					for d: Vector3i in n6:
						var q: Vector3i = p + d
						if not inside_cell(q):
							supported = true
							break
						var qm: int = sim.get_cell(q)
						if qm == 0 or phase_of[qm] != PHASE_SOLID:
							continue
						var lq := q - a
						if lq.x < 0 or lq.y < 0 or lq.z < 0 or lq.x >= dims.x or lq.y >= dims.y or lq.z >= dims.z:
							supported = true
							break
						var lqi := (lq.y * dims.z + lq.z) * dims.x + lq.x
						if seen[lqi] == 2:
							supported = true      # part of a component already found held up
							break
						if seen[lqi]:
							continue
						seen[lqi] = 1
						comp.append(q)
					if comp.size() > max_island:
						supported = true
				if supported:
					for p2: Vector3i in comp:       # (stopped early: mark what it reached as held, for later starts)
						var l2 := p2 - a
						seen[(l2.y * dims.z + l2.z) * dims.x + l2.x] = 2
					continue
				out.islands += 1
				out.cells += comp.size()
				if collect:
					for p3: Vector3i in comp:
						out.list[p3] = true
				if (out.sample as Array).size() < 6:
					(out.sample as Array).append([comp[0], sim.get_material_name(sim.get_cell(comp[0])), comp.size()])
	return out


func _debris_for(m: int) -> int:
	var deb: Dictionary = registry.base.get("debris", {})
	var name: String = sim.get_material_name(m)
	if deb.has(name):
		return int(ids.get(deb[name], 0))
	if electric_of[m] >= 0.5:
		return int(ids.get(deb.get("*metal", "scrap"), 0))
	return int(ids.get(deb.get("*", "rubble"), 0))


## Fire/heat hot spots from the sim's brick lights: [{pos (world), cell, w, color}] (w ~ 0.6 per burning cell).
func hot_spots(max_n := 64) -> Array:
	var out := []
	for l: Dictionary in sim.get_lights(max_n):
		var c: Vector3 = l.pos
		out.append({pos = cell_to_world(c), cell = Vector3i(c), w = float(l.energy), color = l.color})
	return out


## Median / p95 of the recorded timings for a key ("sim", "census").
func timing_stats(key := "sim") -> Dictionary:
	var a: Array = []
	for t in timings:
		a.append(float(t[key]))
	a.sort()
	if a.is_empty():
		return {median = 0.0, p95 = 0.0, max = 0.0, n = 0}
	return {median = a[a.size() / 2], p95 = a[mini(a.size() - 1, int(a.size() * 0.95))], max = a[-1], n = a.size()}
