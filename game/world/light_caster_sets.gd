extends Node3D
## WS9b: each shadowed light of a LightPool gets its own caster set for the solid voxels, so an omni light's six
## cube faces draw one soup each instead of every area soup and tile its range touches (6 faces x 4 lights x
## several casters were most of the dungeon's and inn's draw calls).
##
## The voxel world's area soups (world/shadow_proxy.gd) sit on AREA_LAYER only. Every pooled omni light leaves
## AREA_LAYER and the other lights' layers out of its shadow_caster_mask; a light that casts gets a slot (up to
## SLOT_LAYERS.size()) and a soup on that slot's layer made of the collision chunks its range reaches, rebuilt when
## the pool moves it to another source. The soup holds every solid face within the light's range (whole chunks),
## so the light's shadow map is the same; everything else (props, people, sway twins, the default layer 1) still
## casts into it. Suns and spots keep the default mask, so they still see the area soups. A shadowed light with no
## free slot falls back to the area soups (nothing lost, only more calls). LightPool itself is untouched.
## Sway voxels (hanging strands, moss): the area sway twins are on AREA_LAYER too, and with a static `volume` each
## slot also gets a sway caster: build_mesh of the light's reach (on a worker; the same sway faces and weights,
## since the mesher reads neighbours and plant stacks from the volume) with every non-sway surface removed. Until
## it is ready the light keeps AREA_LAYER in its mask (the area soups and twins: the same shadows, more calls).

const ShadowProxyT := preload("res://world/shadow_proxy.gd")
const AREA_LAYER := 1 << 19                                   # render layer 20
const SLOT_LAYERS: Array[int] = [1 << 15, 1 << 16, 1 << 17, 1 << 18]   # render layers 16-19
const ALL_LAYERS := 0xFFFFF

var pool: LightPool
var chunk_boxes: Array[AABB] = []          # world box of each collision chunk
var chunk_faces: Array = []                # PackedVector3Array per chunk (the same soups as the collision)
var builds := 0                            # per-light soups built (tests)
var _slot_of := {}                         # light instance id -> slot
var _key := []                             # slot -> [position, range] the soup was built for
var _soup: Array[MeshInstance3D] = []
var scene_root: Node                       # other shadowed lights under it skip the per-light soups
var volume: VoxelVolume = null             # static voxel world for the per-light sway casters (null: none)
var vox_scale := 1.0 / 16.0
var vox_offset := Vector3.ZERO             # world = (voxel + vox_offset) * vox_scale
var sway_material: Material = null
var sway_builds := 0
var _sway: Array[MeshInstance3D] = []
var _sway_key := []                        # slot -> [pos, range] of the sway caster shown
var _sway_job := []                        # slot -> [task id, key, out Array] or []
var _scan := 0


func setup(p_pool: LightPool, boxes: Array[AABB], faces: Array, p_scene_root: Node = null) -> Node3D:
	pool = p_pool
	scene_root = p_scene_root
	chunk_boxes = boxes
	chunk_faces = faces
	name = "LightCasterSets"
	process_priority = 100                 # after the pool has placed its lights this frame
	for i in SLOT_LAYERS.size():
		var mi := ShadowProxyT.soup_instance(null, "LightSoup_%d" % i)
		mi.layers = SLOT_LAYERS[i]
		mi.visible = false
		add_child(mi)
		_soup.append(mi)
		_key.append([])
		var sw := MeshInstance3D.new()
		sw.name = "LightSway_%d" % i
		sw.layers = SLOT_LAYERS[i]
		sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sw.visible = false
		sw.add_to_group(ShadowProxyT.PROXY_GROUP)
		add_child(sw)
		_sway.append(sw)
		_sway_key.append([])
		_sway_job.append([])
	add_to_group(&"ws9b_async_casters")
	return self


## Sway casters per light from a static voxel volume (call after setup).
func set_sway_source(vol: VoxelVolume, sc: float, off: Vector3, mat: Material) -> void:
	volume = vol
	vox_scale = sc
	vox_offset = off
	sway_material = mat


## Adds a caster box (e.g. a live region's tile) and returns its index for set_faces().
func add_box(box: AABB, faces: PackedVector3Array) -> int:
	chunk_boxes.append(box)
	chunk_faces.append(faces)
	_invalidate(box)
	return chunk_boxes.size() - 1


## New faces for a box (a burning region's tile was rebuilt): the light soups that reach it are rebuilt.
func set_faces(i: int, faces: PackedVector3Array) -> void:
	chunk_faces[i] = faces
	_invalidate(chunk_boxes[i])


func _invalidate(box: AABB) -> void:
	for s in _key.size():
		var k: Array = _key[s]
		if k.size() == 2:
			var pos: Vector3 = k[0]
			if pos.clamp(box.position, box.end).distance_to(pos) <= float(k[1]):
				_key[s] = []


## The mask of a pooled light: everything but the area soups and the other lights' soups (+ its own, if any).
static func mask_for(slot: int) -> int:
	var m := ALL_LAYERS & ~AREA_LAYER
	for b in SLOT_LAYERS:
		m &= ~b
	if slot >= 0:
		m |= SLOT_LAYERS[slot]
	return m


func _process(_dt: float) -> void:
	refresh()
	_scan -= 1
	if _scan <= 0:
		_scan = 30
		_mask_other_lights()


## Lights that are not the pool's (a sun, the daylight spots, a fire's light) already see the area soups: they
## leave the per-light soups out (they would only be drawn twice).
func _mask_other_lights() -> void:
	if scene_root == null or not is_instance_valid(scene_root):
		return
	var slots := 0
	for b in SLOT_LAYERS:
		slots |= b
	for l: Node in scene_root.find_children("*", "Light3D", true, false):
		if l.get_parent() == pool:
			continue
		var li := l as Light3D
		if li.shadow_caster_mask & slots:
			li.shadow_caster_mask &= ~slots


func refresh() -> void:
	if pool == null or not is_instance_valid(pool):
		return
	var lights: Array = pool.get("_lights")
	var used := {}
	var keep := {}
	for o: OmniLight3D in lights:
		var id := o.get_instance_id()
		if o.visible and o.shadow_enabled and _slot_of.has(id):
			used[int(_slot_of[id])] = true
			keep[id] = _slot_of[id]
	_slot_of = keep
	for o: OmniLight3D in lights:
		var id := o.get_instance_id()
		var slot := -1
		if o.visible and o.shadow_enabled:
			if _slot_of.has(id):
				slot = int(_slot_of[id])
			else:
				for s in SLOT_LAYERS.size():
					if not used.has(s):
						slot = s
						used[s] = true
						_slot_of[id] = s
						break
		if slot >= 0:
			_ensure(slot, o.global_position, o.omni_range)
			var ready := _ensure_sway(slot, o.global_position, o.omni_range)
			o.shadow_caster_mask = mask_for(slot) | (0 if ready else AREA_LAYER)
		elif o.shadow_enabled and o.visible:
			o.shadow_caster_mask = ALL_LAYERS & ~(SLOT_LAYERS[0] | SLOT_LAYERS[1] | SLOT_LAYERS[2] | SLOT_LAYERS[3])
		else:
			o.shadow_caster_mask = mask_for(-1)
	for s in _soup.size():
		_soup[s].visible = used.has(s) and _soup[s].mesh != null
		_sway[s].visible = used.has(s) and _sway[s].mesh != null and _sway_key[s] == _key[s]
	_poll_sway(false)


## True when slot's sway caster matches the light (or there is no sway to cast); else starts building it.
func _ensure_sway(slot: int, pos: Vector3, rng: float) -> bool:
	if volume == null:
		return true                          # no sway source: the scene's sway twins stay on layer 1
	var key := [pos, rng]
	var k: Array = _sway_key[slot]
	if k.size() == 2 and (k[0] as Vector3).is_equal_approx(pos) and is_equal_approx(float(k[1]), rng):
		return true
	var j: Array = _sway_job[slot]
	if not j.is_empty():
		var jk: Array = j[1]
		if (jk[0] as Vector3).is_equal_approx(pos) and is_equal_approx(float(jk[1]), rng):
			return false
		return false                         # a stale build finishes first; the next refresh restarts it
	var sz := volume.get_size()
	var lo := Vector2i(maxi(floori((pos.x - rng) / vox_scale - vox_offset.x), 0), maxi(floori((pos.z - rng) / vox_scale - vox_offset.z), 0))
	var hi := Vector2i(mini(ceili((pos.x + rng) / vox_scale - vox_offset.x) + 1, sz.x), mini(ceili((pos.z + rng) / vox_scale - vox_offset.z) + 1, sz.z))
	var out := [null]
	var vol := volume
	var sc := vox_scale
	var off := vox_offset
	var tid := WorkerThreadPool.add_task(func() -> void:
		out[0] = vol.build_mesh(lo, hi, sc, off) if hi.x > lo.x and hi.y > lo.y else null,
		false, "light sway caster")
	_sway_job[slot] = [tid, key, out]
	return false


## Swaps finished sway builds in (wait: block until every pending one is done).
func _poll_sway(wait: bool) -> void:
	for s in _sway_job.size():
		var j: Array = _sway_job[s]
		if j.is_empty():
			continue
		if not wait and not WorkerThreadPool.is_task_completed(int(j[0])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(j[0]))
		_sway_job[s] = []
		var m: ArrayMesh = (j[2] as Array)[0]
		if m != null:
			for i in range(m.get_surface_count() - 1, -1, -1):
				if m.surface_get_name(i) != "sway":
					m.surface_remove(i)
		_sway[s].mesh = m if m != null and m.get_surface_count() > 0 else null
		if _sway[s].mesh != null:
			_sway[s].set_surface_override_material(0, sway_material)
		_sway_key[s] = j[1]
		sway_builds += 1


## Finishes pending builds now and applies them (tests and the census, before they measure).
func flush_pending() -> void:
	_poll_sway(true)
	refresh()
	_poll_sway(true)
	refresh()


func _exit_tree() -> void:
	for j: Array in _sway_job:
		if not j.is_empty():
			WorkerThreadPool.wait_for_task_completion(int(j[0]))
	for s in _sway_job.size():
		_sway_job[s] = []


func _ensure(slot: int, pos: Vector3, rng: float) -> void:
	var k: Array = _key[slot]
	if k.size() == 2 and (k[0] as Vector3).is_equal_approx(pos) and is_equal_approx(float(k[1]), rng):
		return
	_key[slot] = [pos, rng]
	var parts: Array = []
	for i in chunk_boxes.size():
		var b: AABB = chunk_boxes[i]
		var closest := pos.clamp(b.position, b.end)
		if closest.distance_to(pos) <= rng:
			parts.append(chunk_faces[i])
	_soup[slot].mesh = ShadowProxyT.soup_mesh(ShadowProxyT.merge_faces(parts))
	builds += 1
