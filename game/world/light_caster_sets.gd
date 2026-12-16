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
	return self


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
			o.shadow_caster_mask = mask_for(slot)
		elif o.shadow_enabled and o.visible:
			o.shadow_caster_mask = ALL_LAYERS & ~(SLOT_LAYERS[0] | SLOT_LAYERS[1] | SLOT_LAYERS[2] | SLOT_LAYERS[3])
		else:
			o.shadow_caster_mask = mask_for(-1)
	for s in _soup.size():
		_soup[s].visible = used.has(s) and _soup[s].mesh != null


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
