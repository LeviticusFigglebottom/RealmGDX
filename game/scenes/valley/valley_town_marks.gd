class_name ValleyTownMarks
extends Node
## Belorgard as TownMarks says it stands: burnt, scorched and half-raised houses in the town chunk (CraftCellPatch, a
## baked mesh each, no live fire), their lamps out, and smoke over a fresh ruin. It also tells the record what the fires
## do: a cottage the player's spell burns (MatterWatch's count of what is left), and the Chronicle's own fires by the hour.

const SMOKE_SHADER := preload("res://matter/shaders/matter_gas.gdshader")

var world: Node = null                 # ValleyWorld
var marks: TownMarks = null
var town := 0
var drawn := {}                        # house -> StringName, as the chunk draws it now
var last := {}                         # house -> the last patch's {state, timings, result, error}
var _patch: CraftCellPatch = null
var _patch_for := ""
var _smoke := {}                       # house -> MeshInstance3D
var _tick_seen := -1
var _caster: ValleySpellCaster = null


func setup(p_world: Node, session: Object, p_town: int) -> ValleyTownMarks:
	name = "ValleyTownMarks"
	world = p_world
	marks = TownMarks.of(session)
	town = p_town
	if marks != null:
		marks.set_roll(town, houses())
		marks.sync(town, tick())
		_roll_country()
	return self


## The country's other towns: which of their houses may burn (SettlementPlanner.homes_of). Their burnt houses are laid
## burnt when the country is laid; a page that stands already is redrawn when it is next built.
var _others: Array[int] = []


func _roll_country() -> void:
	var rg: Object = world.get(&"region")
	var design: RegionDesign = rg.get(&"design") if rg != null else null
	if design == null:
		return
	for rec: Dictionary in design.settlement_recs:
		var sid := int(rec.get("settlement_id", 0))
		if sid == 0 or sid == town or _others.has(sid):
			continue
		var homes := SettlementPlanner.homes_of(design, sid)
		if not homes.is_empty():
			marks.set_roll(sid, homes)
			_others.append(sid)


## The cottages of the walked town that the town chunk can redraw.
func houses() -> Array[String]:
	var out: Array[String] = []
	var plan: Variant = world.landscape.site_plan if world != null and world.get(&"landscape") != null else null
	if plan == null:
		return out
	for s: Dictionary in plan.sites:
		if String(s.get("type", "")) == "cottage":
			out.append(String(s.id))
	out.sort()
	return out


func tick() -> int:
	var s: Object = world.get(&"session") if world != null else null
	return int(s.call(&"_current_chronicle_tick")) if s != null else 0


func house_pos(id: String) -> Vector3:
	for s: Dictionary in world.landscape.site_plan.sites:
		if String(s.id) == id:
			var p: Vector2 = s.pos
			return Vector3(p.x, world.landscape.sample_grid_height(p.x, p.y), p.y)
	return Vector3.INF


# ------------------------------------------------------------------ the live fire tells the record

func bind_caster(c: ValleySpellCaster) -> void:
	if c == _caster:
		return
	_caster = c
	c.site_added.connect(_watch)
	c.site_removed.connect(func(site: ValleyMatterSite) -> void: _out(site, true))


func _watch(site: ValleyMatterSite) -> void:
	if marks == null or not houses().has(site.site_id):
		return
	site.watch.fire_started.connect(func(_f: Dictionary) -> void: marks.set_burning(town, site.site_id, _lost(site), "player", tick()))
	site.watch.building_damaged.connect(func(_n: StringName, _f: Dictionary) -> void:
		if not site.watch.fires.is_empty() or marks.burning_house(town) == site.site_id:
			marks.set_burning(town, site.site_id, _lost(site), "player", tick()))
	_quiet[site.site_id] = -1
	_eaten.erase(site.site_id)                    # (a new site counts its ticks from nothing)


# The seconds below are the fire's own (its site's steps, 30 to a second), never the wall clock: a machine on which the
# fire burns more slowly must not call it out sooner.
const OUT_AFTER_S := 15.0              # a fire dies down and flares up again: it is out when nothing has burned this long
var _other := 0
const EMBERS_S := 40.0                 # ... or when it has eaten nothing more of the house this long, though embers glow
const CHANGE_M := 30.0                 # nearer than this the change from the live house to the baked one would be seen
const LEFT_M := 90.0                   # every player farther than this: the house is left to burn
var _looked := 0
var _eaten := {}                       # house -> [percent lost, the site's tick when that last grew]
var _quiet := {}                       # house with a live site -> the site's tick since when nothing burns there (-1: it burns)


func _watch_out() -> void:
	if _caster == null or not is_instance_valid(_caster):
		return
	var now := Time.get_ticks_msec()
	if now - _looked < 1000:
		return
	_looked = now
	for site: ValleyMatterSite in _caster.sites:
		# The fire is over and nobody stands before it: the baked ruin takes the live site's place (its beams lie as beams,
		# its ash in uneven heaps; the simulation's powder settles in even steps).
		if String(marks.house(town, site.site_id).get("state", "")) in ["burnt", "scorched", "scaffold"] and _far(site, CHANGE_M):
			_caster.remove_site(site)
			return
		if not _quiet.has(site.site_id) or String(marks.house(town, site.site_id).get("state", "")) != "burning":
			continue
		var at: int = site.region.tick
		var lost := _lost(site)
		if lost > int(_eaten.get(site.site_id, [-1, 0])[0]):
			_eaten[site.site_id] = [lost, at]
		var alight := not site.watch.fires.is_empty() or site.region.hot_spots(1).size() > 0
		var untouched := lost == 0 and String(marks.house(town, site.site_id).by) == "town"      # lit by the town's fire, not yet caught
		if (alight or untouched) and _far(site):
			# Left to itself: a site nobody is near does not step, so its fire would stand still for ever. It burns down.
			marks.set_burning(town, site.site_id, 100, String(marks.house(town, site.site_id).by), tick())
			_out(site, true, true)
			_caster.remove_site(site)
			return
		if alight and at - int(_eaten[site.site_id][1]) > int(EMBERS_S * 30.0) and lost > 0:
			_out(site, true)                          # only embers are left: it takes nothing more
		elif alight:
			_quiet[site.site_id] = -1
		elif int(_quiet[site.site_id]) < 0:
			_quiet[site.site_id] = at
		elif at - int(_quiet[site.site_id]) > int(OUT_AFTER_S * 30.0):
			_quiet[site.site_id] = -1
			_out(site, false)


const LIGHT_M := 70.0                  # the town's fire burns for real when a player is this near
var caster_of := Callable()            # () -> ValleySpellCaster, made on first use
var _lit := {}                         # house -> the day its live fire was lit


func _far(site: ValleyMatterSite, m := LEFT_M) -> bool:
	for a: Variant in world.get(&"players"):
		if is_instance_valid(a) and (a as Node3D).global_position.distance_to(site.xf.origin) < m:
			return false
	return true


## The town's own fire, seen: the house the record names burns in the thatch as any house does, so that the bucket chain
## comes and a player can help.
func _light(t: int) -> void:
	var id := marks.burning_house(town)
	if id == "" or String(marks.house(town, id).by) != "town" or int(_lit.get(id, -1)) == int(marks.house(town, id).day) or not caster_of.is_valid():
		return
	var at := house_pos(id)
	var near := false
	for a: Variant in world.get(&"players"):
		near = near or (is_instance_valid(a) and (a as Node3D).global_position.distance_to(at) < LIGHT_M)
	if not near:
		return
	var c := caster_of.call() as ValleySpellCaster
	if c == null:
		return
	bind_caster(c)
	var site := c.ensure_site_near(at)            # (built on a worker: null until it is there)
	if site == null or site.site_id != id:
		return
	_lit[id] = int(marks.house(town, id).day)
	var f: Dictionary = site.footprint
	var lo := Vector3(f.from)
	var hi := Vector3(f.to)
	for k in 5:                                    # in the thatch, along one slope
		var cell := Vector3(lerpf(lo.x, hi.x, 0.25 + 0.12 * k), lerpf(lo.y, hi.y, 0.62), lerpf(lo.z, hi.z, 0.3))
		for y in range(int(hi.y), int(lo.y), -1):
			if site.region.sim.get_cell(Vector3i(int(cell.x), y, int(cell.z))) != 0:
				cell.y = y
				break
		site.region.add_heat(0, site.region.cell_to_world(cell), 4.0, 900.0)


## Percent of the house's solid voxels gone.
static func _lost(site: ValleyMatterSite) -> int:
	var f: Dictionary = site.watch.footprints.get(site.footprint_name, {})
	var base := int(f.get("base_solid", 0))
	if base <= 0:
		return 0
	return clampi(100 - 100 * int(site.region.count_box(f.from, f.to, int(f.stride)).solid) / base, 0, 100)


func _out(site: ValleyMatterSite, going: bool, all_of_it := false) -> void:
	if marks == null or String(marks.house(town, site.site_id).get("state", "")) != "burning" or (not going and not site.watch.fires.is_empty()):
		return
	if String(marks.house(town, site.site_id).by) == "town":
		marks.live_fire_out(town, site.site_id, 100 if all_of_it else _lost(site))       # the town's fire goes on in the ledger; this house is decided
		return
	marks.set_burning(town, site.site_id, _lost(site), "player", tick())
	marks.burnt_out(town, site.site_id, tick(), int(world.get(&"local_slot")) if world.get(&"local_slot") != null else 0)


# ------------------------------------------------------------------ the household

var _residents: ValleyResidents = null


func bind_residents(r: ValleyResidents) -> void:
	if r == null or r == _residents or marks == null:
		return
	_residents = r
	r.house_ladder = ladder_of
	r.house_state = func(home: String) -> StringName: return marks.variant_of(town, home)
	if not marks.changed.is_connected(_on_changed):
		marks.changed.connect(_on_changed)
	if not marks.told(town, tick()).is_empty():
		r.settle()                            # a journey taken up again: they wake where they lodge


func _on_changed(at: int, id: String, _state: StringName) -> void:
	if at == town and _residents != null and is_instance_valid(_residents):
		_residents.house_changed(id)


# ------------------------------------------------------------------ the picture

func _process(_dt: float) -> void:
	step()


## One look a frame: the record once an hour of the Chronicle, then at most one house redrawn at a time.
func step(block := false) -> void:
	if marks == null or world == null:
		return
	var t := tick()
	if t / 60 != _tick_seen / 60 or _tick_seen < 0:
		_tick_seen = t
		marks.sync(town, t)
		if not _others.is_empty():
			_other = (_other + 1) % _others.size()        # one of them an hour: each is looked at every day or two
			marks.sync(_others[_other], t)
	_light(t)
	_watch_out()
	if world.get(&"overworld") == null:
		return                                # no drawn town (headless): the record and the fire go on
	if _patch != null:
		if block:
			_patch.finish()
		elif not _patch.poll():
			return
		last[_patch_for] = {"state": String(drawn.get(_patch_for, "")), "timings": _patch.timings.duplicate(), "result": _patch.result.duplicate(), "error": _patch.error}
		_patch = null
		if marks.variant_of(town, _patch_for) == &"scaffold" and _residents != null and is_instance_valid(_residents):
			_residents.house_changed(_patch_for)          # the ladder stands: up with him
	for id: String in houses():
		var want := marks.variant_of(town, id)
		if want != &"" and _live(id):
			continue                          # its own burning site draws it
		if want != StringName(drawn.get(id, &"")):
			_draw(id, want)
			if block:
				step(true)
			return
	_smokes(t)


var _made := {}                        # house -> what its last redrawing left word of ({ladder, off}; written on the worker)
var _ladders := {}                     # house -> {foot, top}, world metres


## The scaffold's ladder at house `id` in the world ({} without one).
func ladder_of(id: String) -> Dictionary:
	if marks.variant_of(town, id) != &"scaffold" or (_patch != null and _patch_for == id):
		return {}
	if not _ladders.has(id):
		var made: Dictionary = _made.get(id, {})
		var l: Array = made.get("ladder", [])
		var ow: Node3D = world.get(&"overworld")
		if l.size() < 6 or ow == null:
			return {}
		var xf: Transform3D = ow.global_transform * (((ow.get(&"dress") as Dictionary)["xf"] as Array)[CraftCellPatch.site_index(ow, id)] as Transform3D)
		var off: Vector3 = made.off
		_ladders[id] = {foot = xf * (Vector3(l[0], l[1], l[2]) / 16.0 + off), top = xf * (Vector3(l[3], l[4], l[5]) / 16.0 + off)}
	return _ladders[id]


## A prefab's own offset from its volume's corner, metres (VoxelCraft.finish_structure).
static func _prefab_off(meta: Dictionary) -> Vector3:
	if int(meta.get("m", 2)) == 1:
		return Vector3(-float(int(meta.lot[0]) + 4) * 0.5, -float(meta.gy), -float(int(meta.lot[2]) + 4) * 0.5) / 16.0
	return Vector3(-float(int(meta.lo[0]) + int(meta.hi[0]) + 1) * 0.5, -float(meta.y0), -float(int(meta.lo[2]) + int(meta.hi[2]) + 1) * 0.5) / 16.0


func _live(id: String) -> bool:
	return _caster != null and is_instance_valid(_caster) and _caster.sites.any(func(s: ValleyMatterSite) -> bool: return s.site_id == id)


func _draw(id: String, want: StringName) -> void:
	var ow: Node = world.get(&"overworld")
	drawn[id] = want
	var si := CraftCellPatch.site_index(ow, id)
	if si < 0:
		return
	_patch_for = id
	if want == &"":
		_patch = CraftCellPatch.restore_site(ow, id)
		return
	var sd := int((((ow.get(&"dress") as Dictionary)["sites"] as Array)[si] as Dictionary)["seed"])
	var mats: Dictionary = (M4BiomeData.profile(&"temperate_meadow", &"hearthfolk").get("materials", {}) as Dictionary).duplicate(true)
	var made := {}
	_ladders.erase(id)
	_made[id] = made
	_patch = CraftCellPatch.replace_site(ow, id, func(vol: VoxelVolume, meta: Dictionary) -> void:
		var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else null
		made["ladder"] = (HouseState.apply(vol, pal, mats, want, sd, int(meta.get("y0", meta.get("gy", -1)))) as Dictionary).get("ladder", [])
		made["off"] = _prefab_off(meta))
	_patch.light_scale = 0.0 if marks.empty_house(town, id) else 0.4


## A column of smoke: the gas shader's own billboards on a few fixed points, for a day after the fire.
func _smokes(t: int) -> void:
	for id: String in houses():
		var on := marks.smokes(town, id, t) and not _live(id) and DisplayServer.get_name() != "headless"
		if on == _smoke.has(id):
			continue
		if not on:
			(_smoke[id] as Node).queue_free()
			_smoke.erase(id)
			continue
		var m := MeshInstance3D.new()
		m.name = "Smoke_%s" % id
		m.mesh = smoke_mesh(hash(id))
		var sm := ShaderMaterial.new()
		sm.shader = SMOKE_SHADER
		m.material_override = sm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 8.0
		add_child(m)
		m.global_position = house_pos(id) + Vector3(0.0, 1.0, 0.0)
		_smoke[id] = m


## Billboards in the form MatterSim.build_gas_mesh gives them (corners in UV, size and hash in UV2, colour and density).
static func smoke_mesh(seed: int, n := 70) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var h := FireDamagePass._h(i, seed)
		var p := Vector3((h % 100) / 100.0 * 4.4 - 2.2, ((h >> 7) % 100) / 100.0 * 1.6, ((h >> 14) % 100) / 100.0 * 4.0 - 2.0)
		var b := v.size()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(p)
			uv.append(c)
			uv2.append(Vector2(0.9 + (h >> 21) % 60 / 100.0, (h % 97) / 2550.0))
			col.append(Color.from_string("#4a4642", Color.GRAY) * Color(1, 1, 1, 0.0) + Color(0, 0, 0, 0.42))
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return am


func _exit_tree() -> void:
	if marks != null and marks.changed.is_connected(_on_changed):
		marks.changed.disconnect(_on_changed)
	if _patch != null:
		_patch.cancel()
		_patch = null
