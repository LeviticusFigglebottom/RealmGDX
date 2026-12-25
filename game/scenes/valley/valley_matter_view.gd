class_name ValleyMatterView
extends MatterView
## The look of a valley matter site when its MatterSim steps on a worker thread (ws6b; ValleySpellCaster async
## stepping). MatterView remeshes on the main thread inside its frame budget (pump_remesh: 8 ms voxel + 5 ms fluid);
## here the meshes are built on the worker right after the step, while nothing else touches the sim, and the main
## thread only swaps the finished meshes in (a few per frame) and moves the fire lights.
##   worker : build_after_step(region, eye_local, budget_ms, pending) -> {voxel: {chunk: mesh}, fluid: {chunk: [liq, gas]}, spots}
##   main   : apply_built(res, delta)                  (MeshInstance3D swaps, lights, embers, arcs)
## The site's first meshes are built on the worker too (build_all, in the same task that builds the site), so a site
## waking costs the main thread its node swaps only. The look is MatterView's own (materials, lights, embers, arcs).

## Main thread: at most this many chunk meshes are swapped in per frame; the rest wait for the next frame.
var swaps_per_frame := 6
var _queued_voxel := {}        # chunk -> ArrayMesh, built and not swapped in yet
var _queued_fluid := {}        # chunk -> [liquid ArrayMesh or null, gas ArrayMesh or null]
var _gas := {}                 # chunk -> MeshInstance3D of the gas surfaces (MatterView's _fluid holds the liquid)
var _spots: Array = []
var last_apply := {}           # {voxel, fluid, backlog} of the last apply (tests, perf report)
var _aging: Array = []         # [node, age_s, life_s, fade (OmniLight3D energy at birth, or -1)]: bolt motes, flashes


## Worker (or anywhere the sim is quiet): every chunk's meshes, for a site that has just been built.
static func build_all(r: MatterRegion) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var off := Vector3(r.origin) + r.voxel_offset
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:25")
	var g: Vector2i = r.sim.get_chunk_grid()
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:26")
	var vox := {}
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:27")
	var flu := {}
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:28")
	for c in g.x * g.y:
		var rc := r.chunk_rect(c)
		vox[c] = r.volume.build_mesh(rc.position, rc.end, r.voxel_m, off)
		flu[c] = _fluid_mesh(r, c, off)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:32")
	r.sim.take_dirty_chunks()
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:33")
	r.sim.take_fluid_chunks()
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_all:34")
	return {voxel = vox, fluid = flu, spots = r.hot_spots(FIRE_LIGHTS)}


## Worker, right after a step: rebuilds dirty voxel chunks (nearest `eye` first) and changed fluid chunks until
## `budget_ms` is spent (at least one of each kind that is waiting); the rest stay dirty for the next step.
static func build_after_step(r: MatterRegion, eye_local: Vector3, budget_ms: float, pending_fluid: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t0 := Time.get_ticks_usec()
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:41")
	var off := Vector3(r.origin) + r.voxel_offset
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:42")
	var near := r.world_to_cell(eye_local)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:43")
	var vox := {}
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:44")
	while vox.is_empty() or (Time.get_ticks_usec() - t0) / 1000.0 < budget_ms * 0.7:
		var one: PackedInt32Array = r.sim.take_dirty_chunks_budget(1, near)
		if one.is_empty():
			break
		var rc := r.chunk_rect(one[0])
		vox[one[0]] = r.volume.build_mesh(rc.position, rc.end, r.voxel_m, off)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:50")
	for c: int in r.sim.take_fluid_chunks():
		pending_fluid[c] = true
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:52")
	var flu := {}
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:53")
	for c: int in pending_fluid.keys():
		if not flu.is_empty() and (Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			break
		pending_fluid.erase(c)
		flu[c] = _fluid_mesh(r, c, off)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd build_after_step:58")
	return {voxel = vox, fluid = flu, spots = r.hot_spots(FIRE_LIGHTS), backlog = r.sim.get_dirty_chunk_count(),
		ms = (Time.get_ticks_usec() - t0) / 1000.0}


## [liquid mesh or null, gas mesh or null] of a chunk (two meshes: no readback of mesh arrays off the main thread).
static func _fluid_mesh(r: MatterRegion, c: int, off: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var liq: ArrayMesh = r.sim.build_liquid_mesh(c, r.voxel_m, off)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _fluid_mesh:65")
	var gas: ArrayMesh = r.sim.build_gas_mesh(c, r.voxel_m, off)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _fluid_mesh:66")
	return [liq if liq.get_surface_count() > 0 else null, gas if gas.get_surface_count() > 0 else null]


## Main thread: binds to a region whose first meshes were built elsewhere (build_all). No sim access here.
func bind_prebuilt(r: MatterRegion, built: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	region = r
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd bind_prebuilt:72")
	auto = false
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd bind_prebuilt:73")
	queue_built(built)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd bind_prebuilt:74")
	_flush(1 << 30)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd bind_prebuilt:75")
	var look: Dictionary = LightPool.LOOK[LightPool.Kind.FIRE]
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd bind_prebuilt:76")
	for i in FIRE_LIGHTS:
		var o := OmniLight3D.new()
		o.light_color = look.color
		o.omni_range = look.range
		o.omni_attenuation = look.atten
		o.light_size = look.size
		o.light_specular = look.specular
		o.shadow_enabled = i == 0
		o.visible = false
		add_child(o)
		_lights.append(o)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd bind_prebuilt:87")
	_embers = _make_embers()


## Main thread: takes a worker's build result (newer meshes replace queued older ones of the same chunk).
func queue_built(res: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for c: int in res.get("voxel", {}):
		_queued_voxel[c] = res.voxel[c]
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd queue_built:94")
	for c: int in res.get("fluid", {}):
		_queued_fluid[c] = res.fluid[c]
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd queue_built:96")
	if res.has("spots"):
		_spots = res.spots


## Main thread, each frame: swaps in up to swaps_per_frame finished meshes, moves the fire lights, ages the arcs.
## Never touches the sim (the worker may be stepping it).
func apply_built(delta: float) -> void:
	var zzt := Time.get_ticks_usec()
	_time += delta
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd apply_built:104")
	var n := _flush(swaps_per_frame)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd apply_built:105")
	_apply_fire(_spots)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd apply_built:106")
	for i in range(_arcs.size() - 1, -1, -1):
		_arcs[i][1] += delta
		if _arcs[i][1] > ARC_LIFE_S:
			_arcs[i][0].queue_free()
			_arcs.remove_at(i)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd apply_built:111")
	for i in range(_aging.size() - 1, -1, -1):
		var a: Array = _aging[i]
		a[1] = float(a[1]) + delta
		if not is_instance_valid(a[0]):
			_aging.remove_at(i)
			continue
		if float(a[3]) >= 0.0:
			(a[0] as OmniLight3D).light_energy = float(a[3]) * maxf(0.0, 1.0 - float(a[1]) / float(a[2]))
		if float(a[1]) >= float(a[2]):
			(a[0] as Node).queue_free()
			_aging.remove_at(i)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd apply_built:122")
	last_apply = {swapped = n, backlog = _queued_voxel.size() + _queued_fluid.size()}


func _flush(limit: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flush:127")
	for c: int in _queued_voxel.keys():
		if n >= limit:
			return n
		_set_voxel(c, _queued_voxel[c])
		_queued_voxel.erase(c)
		n += 1
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flush:133")
	for c: int in _queued_fluid.keys():
		if n >= limit:
			return n
		_set_fluid(c, _queued_fluid[c])
		_queued_fluid.erase(c)
		n += 1
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flush:139")
	return n


func _set_fluid(c: int, pair: Array) -> void:
	var zzt := Time.get_ticks_usec()
	_set_fluid_part(_fluid, c, pair[0], true)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _set_fluid:144")
	_set_fluid_part(_gas, c, pair[1], false)


func _set_fluid_part(table: Dictionary, c: int, m: ArrayMesh, liquid: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var mi: MeshInstance3D = table.get(c)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _set_fluid_part:149")
	if m == null:
		if mi:
			mi.queue_free()
			table.erase(c)
		return
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _set_fluid_part:154")
	if mi == null:
		mi = MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		table[c] = mi
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _set_fluid_part:159")
	mi.mesh = m
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _set_fluid_part:160")
	for i in m.get_surface_count():
		mi.set_surface_override_material(i, mat_liquid if liquid else (mat_gas_add if m.surface_get_name(i) == "add" else mat_gas))


## MatterView._update_fire with the hot spots the worker read after its step.
func _apply_fire(spots: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var look: Dictionary = LightPool.LOOK[LightPool.Kind.FIRE]
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _apply_fire:167")
	for i in _lights.size():
		var o := _lights[i]
		if i < spots.size():
			var s: Dictionary = spots[i]
			o.visible = true
			o.position = s.pos + Vector3(0, 0.25, 0)
			var col: Color = s.color
			o.light_color = look.color.lerp(col, 0.35)
			var fl := 1.0 + float(look.flicker) * (sin(_time * 13.0 + i * 2.1) * 0.6 + sin(_time * 23.7 + i) * 0.4)
			o.light_energy = clampf(float(s.w), 0.2, 2.0) * float(look.energy) * fl
		else:
			o.visible = false
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _apply_fire:179")
	if _embers != null:
		_embers.emitting = not spots.is_empty()
		if not spots.is_empty():
			_embers.position = spots[0].pos


## MatterView's bolt mote, aged here instead of by a SceneTree timer (frees itself 3 s after it first moves).
func _on_bolt(id: int, _from: Vector3, to: Vector3, substance: String) -> void:
	var zzt := Time.get_ticks_usec()
	var mi: MeshInstance3D = _bolts.get(id)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _on_bolt:188")
	if mi == null or not is_instance_valid(mi):
		mi = MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.07
		sm.height = 0.14
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = _color_of(substance) * 3.0
		mi.material_override = m
		add_child(mi)
		_bolts[id] = mi
		_aging.append([mi, 0.0, 3.0, -1.0])
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _on_bolt:201")
	mi.position = to


## MatterView's impact flash, faded here instead of by a tween.
func _flash(p: Vector3, substance: String, scale := 1.0) -> void:
	var zzt := Time.get_ticks_usec()
	var o := OmniLight3D.new()
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flash:207")
	o.light_color = _color_of(substance)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flash:208")
	o.light_energy = 3.0 * scale
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flash:209")
	o.omni_range = 4.0 * scale
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flash:210")
	o.position = p
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flash:211")
	add_child(o)
	zzt = LoadTrace.zz(zzt, "valley_matter_view.gd _flash:212")
	_aging.append([o, 0.0, 0.35, 3.0 * scale])


## The number of drawn chunk meshes (tests: the site's drawable).
func drawn_chunks() -> int:
	var zzt := Time.get_ticks_usec()
	return _voxel.size()
