class_name EarthWaysDitch
extends RefCounted
## What fire and water make of dug ground.
##   FIRE   a house that burns is a ValleyMatterSite: the building and its yard in 1/16 m cells, the yard's top row grass
##          that burns. Ground dug away there is taken out of those cells too (when the site wakes, and as it is dug), so
##          the fire itself finds nothing to go over on: a trench round a wall is a firebreak by the matter's own rules.
##   WATER  a hole that lies under the river's level and is joined to it by dug ground fills to that level: people swim or
##          wade in it, horses and boats ask it, by the valley's one question (ValleyWorld.query_water_y, one line). Earth
##          set back in the way (a bank) keeps it out. The wet columns are found again whenever ground near them changes,
##          and after a load from the mouths that were saved (`earth_ways` shared `ditch`).
## The water is counted here on the main thread (bounded) and drawn from a mesh a worker makes.

const CELL := EarthWaysEarth.CELL_M
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const JOIN := 3                         # columns of wet bank a ditch still draws through

## Who asks for water may be a worker (the residents' ground, a page): what stands wet is handed over under a lock.
static var _lock := Mutex.new()
static var _stands: Dictionary[int, Dictionary] = {}      # ValleyWorld instance id -> {Vector2i column: level}
static var _active_world: WeakRef = null

var wet: Dictionary[Vector2i, float] = {}
var bared := 0                          # tests: matter cells taken away for dug ground
var _earth: Object = null
var _caster: ValleySpellCaster = null
var _lv: WeakRef = null
var _columns: Dictionary[Vector2i, bool] = {}    # dug columns heard of (this run)
var _changed: Array[Vector3i] = []      # cells changed since the last tick
var _marks := {}                        # who has looked at the changes: name -> how many he had seen
var _log: Array[Vector3] = []           # places changed, newest last (bounded), for moved_near
var _log_n := 0
var _seen_load := -1
var _world := 0
var _mesh_task := -1
var _mesh_out: Array = []
var _mi: MeshInstance3D = null
var _told_water := false
var _told_bank := false
var _told_fire: Dictionary = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _mesh_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_mesh_task)      # the world is left while the water is being meshed
		_mesh_task = -1


static func num(key: String) -> float:
	return EarthWays.num("ditch", key)


## ValleyWorld.query_water_y (one line): the level of ditch water at (x, z), -INF where there is none.
static func water_y(world: Object, x: float, z: float) -> float:
	_lock.lock()
	var y := -INF
	if not _stands.is_empty() and _stands.has(world.get_instance_id()):
		y = float(_stands[world.get_instance_id()].get(Vector2i(floori(x / CELL), floori(z / CELL)), -INF))
	_lock.unlock()
	return y


## `cols` is what stands wet on `world` from now on (kept as it is given: nobody changes it after).
static func _hand_over(world: Object, cols: Dictionary) -> void:
	_lock.lock()
	_stands.clear()                      # one walked world at a time
	var has_wet := not cols.is_empty()
	if has_wet:
		_stands[world.get_instance_id()] = cols
	_lock.unlock()
	if _active_world != null:
		var prev := _active_world.get_ref() as ValleyWorld
		if prev != null and is_instance_valid(prev) and prev != world:
			prev._ditch_active = false
	if world is ValleyWorld:
		(world as ValleyWorld)._ditch_active = has_wet
		_active_world = weakref(world) if has_wet else null


## True when ground has changed within `r` of `p` since `who` last asked (the first asking counts as a change).
func moved_near(p: Vector3, r: float, who: StringName) -> bool:
	var seen := int(_marks.get(who, -1))
	_marks[who] = _log_n
	if seen < 0:
		return true
	for i in mini(_log_n - seen, _log.size()):
		var q := _log[_log.size() - 1 - i]
		if Vector2(q.x - p.x, q.z - p.z).length() <= r:
			return true
	return _log_n - seen > _log.size()


## How often the ground has changed since this began.
func changes() -> int:
	return _log_n


func tick(lv: Node, slot: int, ew: EarthWays) -> void:
	_bind(lv)
	if _mesh_task >= 0 and WorkerThreadPool.is_task_completed(_mesh_task):
		WorkerThreadPool.wait_for_task_completion(_mesh_task)
		_mesh_task = -1
		_show_mesh(lv)
	if _earth == null:
		return
	var st := EarthWays.state(lv)
	var w: Object = lv.get(&"world")
	if _seen_load != st.load_seq or _world != w.get_instance_id():
		_seen_load = st.load_seq
		_world = w.get_instance_id()
		wet = {}
		_hand_over(w, wet)
		_columns.clear()
		for m: Variant in (st.part("ditch").get("mouths", []) as Array):
			_columns[Vector2i(int((m as Array)[0]), int((m as Array)[1]))] = true
		if not _columns.is_empty():
			flood(lv)
	if not _changed.is_empty():
		var near := false
		for c: Vector3i in _changed:
			_columns[Vector2i(c.x, c.z)] = true
			near = near or _near_water(lv, Vector2i(c.x, c.z))
		for s: ValleyMatterSite in (_caster.sites if _caster != null and is_instance_valid(_caster) else ([] as Array[ValleyMatterSite])):
			_bare(lv, s, _changed)
		_changed.clear()
		if near:
			var was := wet.size()
			flood(lv)
			if was == 0 and not wet.is_empty() and not _told_water:
				_told_water = true
				ew.say(lv, EarthWays.word("ditch_water"), slot)
			elif wet.size() < was and not _told_bank:
				_told_bank = true
				ew.say(lv, EarthWays.word("ditch_bank"), slot)
	_watch_fire(lv, slot, ew)


func _bind(lv: Node) -> void:
	_lv = weakref(lv)
	var e := EarthWaysEarth.node(lv)
	if e != _earth:
		_earth = e
		if e != null and not e.is_connected(&"earth_changed", _on_earth_changed):
			e.connect(&"earth_changed", _on_earth_changed)
	var c: Variant = lv.get(&"_spells")
	if c is ValleySpellCaster and is_instance_valid(c) and c != _caster:
		_caster = c as ValleySpellCaster
		if not _caster.site_added.is_connected(_on_site):
			_caster.site_added.connect(_on_site)
		for s: ValleyMatterSite in _caster.sites:
			_on_site(s)


func _on_earth_changed(_slot: int, cells: Array[Vector3i], _what: StringName) -> void:
	_changed.append_array(cells)
	if not cells.is_empty():
		_log.append(EarthWaysEarth.centre_of(cells[0]))
		_log_n += 1
		if _log.size() > 64:
			_log.pop_front()


# ------------------------------------------------------------------ fire

## A house woke for the matter: what has been dug out of its yard is not there for the fire either.
func _on_site(site: ValleyMatterSite) -> void:
	var lv := _lv.get_ref() as Node if _lv != null else null
	if lv == null or not is_instance_valid(lv) or _earth == null:
		return
	var b := _yard(site)
	var cells: Array[Vector3i] = []
	for x in range(floori(b.position.x / CELL), ceili(b.end.x / CELL)):
		for z in range(floori(b.position.y / CELL), ceili(b.end.y / CELL)):
			if EarthWaysEarth.dug_depth(lv, (x + 0.5) * CELL, (z + 0.5) * CELL) > 0.01:
				var top := roundi(EarthWaysEarth.base_y(lv, (x + 0.5) * CELL, (z + 0.5) * CELL) / CELL)
				for y in range(top - 8, top):
					var c := Vector3i(x, y, z)
					if not EarthWaysEarth.solid(lv, c):
						cells.append(c)
	_bare(lv, site, cells)


## The site's box on the ground (world x, z).
static func _yard(site: ValleyMatterSite) -> Rect2:
	var a := site.to_world(site.region.cell_to_world(Vector3.ZERO))
	var b := site.to_world(site.region.cell_to_world(Vector3(site.region.size)))
	return Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z))


## Takes the matter cells of dug `cells` out of `site`, and what grew on them; puts bare dirt back where they are solid.
func _bare(lv: Node, site: ValleyMatterSite, cells: Array[Vector3i]) -> void:
	var r := site.region
	if r == null or r.sim == null:
		return
	var box := _yard(site)
	var dirt := int(r.ids.get("dirt", 0))
	for c: Vector3i in cells:
		var p := EarthWaysEarth.centre_of(c)
		if not box.has_point(Vector2(p.x, p.z)):
			continue
		var open := not EarthWaysEarth.solid(lv, c)
		var grown := 0.25 if open and not EarthWaysEarth.solid(lv, c + Vector3i.UP) else 0.0      # the tufts over it
		var a := r.cell_of(site.to_local(p - Vector3(0.125, 0.125, 0.125) + Vector3.ONE * 0.01))
		var b := r.cell_of(site.to_local(p + Vector3(0.125, 0.125 + grown, 0.125) - Vector3.ONE * 0.01))
		var lo := a.min(b).max(Vector3i(0, 1, 0))
		var hi := a.max(b).min(r.size - Vector3i.ONE)
		if lo.x > hi.x or lo.y > hi.y or lo.z > hi.z:
			continue
		var f: Vector3i = site.footprint.get("from", Vector3i.ONE * 100000)
		var t: Vector3i = site.footprint.get("to", -Vector3i.ONE)
		if hi.x >= f.x and lo.x <= t.x and hi.z >= f.z and lo.z <= t.z:
			continue                                   # under the house itself nothing is touched
		r.sim.paint_box(lo, hi, 0 if open else dirt, false)
		bared += 1


## Says it once a house when the fire has come to a trench and stands there.
func _watch_fire(lv: Node, slot: int, ew: EarthWays) -> void:
	if _caster == null or not is_instance_valid(_caster) or bared == 0:
		return
	for s: ValleyMatterSite in _caster.sites:
		if _told_fire.has(s.site_id) or s.region == null:
			continue
		for h: Dictionary in s.region.hot_spots(24):
			var p := s.to_world(h.get("pos", Vector3.INF) as Vector3) if h.get("pos") is Vector3 else Vector3.INF
			if p.is_finite() and _dug_beside(lv, p):
				_told_fire[s.site_id] = true
				ew.say(lv, EarthWays.word("ditch_fire"), slot)
				break


func _dug_beside(lv: Node, p: Vector3) -> bool:
	for d: Vector2i in SIDES:
		if EarthWaysEarth.dug_depth(lv, p.x + d.x * 0.375, p.z + d.y * 0.375) >= num("fire_depth_m") - 0.01:
			return true
	return false


# ------------------------------------------------------------------ water

func _near_water(lv: Node, c: Vector2i) -> bool:
	if wet.has(c):
		return true
	var w: Object = lv.get(&"world")
	return float(w.call(&"river_edge_at", (c.x + 0.5) * CELL, (c.y + 0.5) * CELL)) <= num("water_reach_m")


func _open_water(w: Object, c: Vector2i) -> float:
	var x := (c.x + 0.5) * CELL
	var z := (c.y + 0.5) * CELL
	return float(w.call(&"natural_water_y", Vector3(x, 0.0, z)))


## Finds every column the river reaches through dug ground. Returns how many are wet.
func flood(lv: Node) -> int:
	var w: Object = lv.get(&"world")
	var found: Dictionary[Vector2i, float] = {}
	var mouths: Array = []
	var queue: Array[Vector2i] = []
	var under := num("fill_below_m")
	var cap := int(num("water_cells"))
	for c: Vector2i in _columns:
		if found.has(c):
			continue
		var y := EarthWaysEarth.ground_y(lv, (c.x + 0.5) * CELL, (c.y + 0.5) * CELL)
		var lvl := -INF
		for d: Vector2i in SIDES:
			for k in range(1, JOIN + 1):
				lvl = maxf(lvl, _open_water(w, c + d * k))
		if not is_finite(lvl) or y > lvl - under or is_finite(_open_water(w, c)):
			continue
		mouths.append([c.x, c.y])
		found[c] = lvl
		queue.append(c)
		var i := 0
		while i < queue.size() and found.size() < cap:
			var q := queue[i]
			i += 1
			for d: Vector2i in SIDES:
				var n := q + d
				if found.has(n):
					continue
				var nx := (n.x + 0.5) * CELL
				var nz := (n.y + 0.5) * CELL
				if EarthWaysEarth.dug_depth(lv, nx, nz) < 0.01 or EarthWaysEarth.ground_y(lv, nx, nz) > lvl - under or is_finite(_open_water(w, n)):
					continue
				found[n] = lvl
				queue.append(n)
		queue.clear()
	wet = found
	_hand_over(w, wet)
	var part := EarthWays.state(lv).part("ditch")
	if mouths.is_empty():
		part.erase("mouths")
	else:
		part["mouths"] = mouths.slice(0, 256)
	_start_mesh()
	return wet.size()


func _start_mesh() -> void:
	if DisplayServer.get_name() == "headless" or _mesh_task >= 0:
		return
	var cols := PackedVector3Array()
	for c: Vector2i in wet:
		cols.append(Vector3(c.x, wet[c], c.y))
	_mesh_out = [null]
	_mesh_task = WorkerThreadPool.add_task(EarthWaysDitch._mesh_job.bind(cols, _mesh_out), false, "ditch water")  # l10n: ok (a worker's task by name)


## Worker: one quad a column, at the water's level.
static func _mesh_job(cols: PackedVector3Array, out: Array) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for c: Vector3 in cols:
		var a := Vector3(c.x * CELL, c.y, c.z * CELL)
		var b := a + Vector3(CELL, 0.0, 0.0)
		var d := a + Vector3(0.0, 0.0, CELL)
		var e := a + Vector3(CELL, 0.0, CELL)
		v.append_array(PackedVector3Array([a, b, e, a, e, d]))
		for _i: int in 6:
			n.append(Vector3.UP)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	out[0] = arr if not v.is_empty() else null


func _show_mesh(lv: Node) -> void:
	if _mi != null and is_instance_valid(_mi):
		_mi.queue_free()
	_mi = null
	if _mesh_out.is_empty() or _mesh_out[0] == null or wet.is_empty():
		return
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _mesh_out[0] as Array)
	_mi = MeshInstance3D.new()
	_mi.name = "EarthWaysWater"
	_mi.mesh = m
	_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mi.material_override = VoxelOverworld.water_material(float(wet.values()[0]))
	lv.add_child(_mi)
