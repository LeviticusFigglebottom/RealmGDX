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
	return self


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
	site.watch.fire_out.connect(func(_f: Dictionary) -> void: _out(site, false))


## Percent of the house's solid voxels gone.
static func _lost(site: ValleyMatterSite) -> int:
	var f: Dictionary = site.watch.footprints.get(site.footprint_name, {})
	var base := int(f.get("base_solid", 0))
	if base <= 0:
		return 0
	return clampi(100 - 100 * int(site.region.count_box(f.from, f.to, int(f.stride)).solid) / base, 0, 100)


func _out(site: ValleyMatterSite, going: bool) -> void:
	if marks == null or String(marks.house(town, site.site_id).get("state", "")) != "burning" or (not going and not site.watch.fires.is_empty()):
		return
	marks.set_burning(town, site.site_id, _lost(site), "player", tick())
	marks.burnt_out(town, site.site_id, tick(), int(world.get(&"local_slot")) if world.get(&"local_slot") != null else 0)


# ------------------------------------------------------------------ the household

var _residents: ValleyResidents = null


func bind_residents(r: ValleyResidents) -> void:
	if r == null or r == _residents or marks == null:
		return
	_residents = r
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
	if marks == null or world == null or world.get(&"overworld") == null:
		return
	var t := tick()
	if t / 60 != _tick_seen / 60 or _tick_seen < 0:
		_tick_seen = t
		marks.sync(town, t)
	if _patch != null:
		if block:
			_patch.finish()
		elif not _patch.poll():
			return
		last[_patch_for] = {"state": String(drawn.get(_patch_for, "")), "timings": _patch.timings.duplicate(), "result": _patch.result.duplicate(), "error": _patch.error}
		_patch = null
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
	_patch = CraftCellPatch.replace_site(ow, id, func(vol: VoxelVolume, _meta: Dictionary) -> void:
		var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else null
		HouseState.apply(vol, pal, mats, want, sd))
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
static func smoke_mesh(seed: int, n := 26) -> ArrayMesh:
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
			uv2.append(Vector2(0.75 + (h >> 21) % 40 / 100.0, (h % 97) / 2550.0))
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
