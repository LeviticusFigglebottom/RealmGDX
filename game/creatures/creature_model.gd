class_name CreatureModel
extends Resource
## One built creature (a species in its outfits): mesh arrays, one painted image per coat, its clips sampled for
## crowds. Built by CreatureLibrary from the data; the game's own are kept built in res://creatures/baked
## (tools/creatures/bake_creatures.gd) and used while `source` still matches the data they came from.

@export var key := ""
@export var source := 0
@export var arrays: Array = []
@export var veil: Array = []                         # what one sees through (CreatureLibrary.VEILS), the mesh's second surface
@export var size := 64
@export var coats: PackedStringArray = []
@export var pixels: Array[PackedByteArray] = []      # one PNG per coat, size x size
@export var bounds := AABB()
@export var bone_count := 0
@export var clip_names: PackedStringArray = []
@export var clip_loop := 0
@export var clip_rows: PackedByteArray = []          # half-float RGBA, bone_count * 3 wide, clips * SAMPLES high

var spec: Dictionary = {}
var _skin: ArrayMesh = null
var _crowd: ArrayMesh = null
var _tex: Texture2DArray = null
var _skin_mat: ShaderMaterial = null
var _crowd_mat: ShaderMaterial = null
var _turn := Mutex.new()               # a model is shared: a lair's worker, the country's worker and the frame may ask for the same one at once,
                                       # and the first to ask fills it. (A Mutex counts: who has it may take it again.)
static var takes_turns := true         # tests only


func coat_index(coat: String) -> int:
	return maxi(0, coats.find(coat))


func clip_index(clip: String) -> int:
	return clip_names.find(clip)


func texture() -> Texture2DArray:
	if takes_turns:
		_turn.lock()
	if not is_instance_valid(_tex):
		var imgs: Array[Image] = []
		for p in pixels:
			var im := Image.new()
			im.load_png_from_buffer(p)
			im.convert(Image.FORMAT_RGBA8)
			im.generate_mipmaps()
			imgs.append(im)
		var made := Texture2DArray.new()       # whole before anyone else can see it
		made.create_from_images(imgs)
		_tex = made
	var out := _tex
	if takes_turns:
		_turn.unlock()
	return out


func clip_image() -> Image:
	return Image.create_from_data(bone_count * 3, clip_names.size() * CreatureLibrary.SAMPLES, false, Image.FORMAT_RGBAH, clip_rows)


## A bit for each of these clips that the body has.
func _mask(names: Array) -> int:
	var out := 0
	for i in clip_names.size():
		out |= int(names.has(String(clip_names[i]))) << i
	return out


func _material(crowd: bool, through := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://creatures/creature_veil.gdshader") if through else preload("res://creatures/creature.gdshader")
	m.set_shader_parameter(&"coats", texture())
	m.set_shader_parameter(&"crowd", crowd)
	m.set_shader_parameter(&"crisp_cut", spec.has("stature"))      # a monster: far off, a cut hat left specks over the head
	m.set_shader_parameter(&"fine", typeof(arrays[Mesh.ARRAY_CUSTOM0]) != TYPE_NIL)
	m.set_shader_parameter(&"span", float((spec.get("stature", {}) as Dictionary).get("height", 1.4)))
	var hot: int = 0
	for i in clip_names.size():
		if String(clip_names[i]) in ["rear", "strike", "rear2", "strike2", "breath", "signature"] or (spec.get("hot", []) as Array).has(String(clip_names[i])):
			hot |= 1 << i
	m.set_shader_parameter(&"hot_mask", hot)
	var still := spec.get("still", {}) as Dictionary       # {clip: 1 | -1}: he is stone in it; 1 with a clip that ends: it comes over him, -1: he wakes
	var stone: Array[int] = [0, 0, 0]
	for n: String in still:
		var at := clip_names.find(n)
		if at >= 0:
			stone[2 if int(still[n]) < 0 else (0 if (clip_loop >> at) & 1 else 1)] |= 1 << at
	m.set_shader_parameter(&"stone_whole", stone[0])
	m.set_shader_parameter(&"stone_comes", stone[1])
	m.set_shader_parameter(&"stone_goes", stone[2])
	m.set_shader_parameter(&"end_mask", _mask(["dead"] + (spec.get("ends", []) as Array)))
	m.set_shader_parameter(&"draw_mask", _mask(spec.get("draws", []) as Array))
	m.set_shader_parameter(&"cool_mask", _mask(spec.get("cools", []) as Array))
	m.set_shader_parameter(&"blood", Blood.colour_of(String(spec.get("id", ""))))
	for k: Variant in (spec.get("look", {}) as Dictionary):      # {"rim", "eye_shine"}: a beast of the dark woods
		m.set_shader_parameter(StringName(String(k)), float(spec["look"][k]))
	if crowd:
		m.set_shader_parameter(&"clip_tex", ImageTexture.create_from_image(clip_image()))
		m.set_shader_parameter(&"samples", CreatureLibrary.SAMPLES)
		m.set_shader_parameter(&"loop_mask", clip_loop)
	return m


static func _add(to: ArrayMesh, a: Array) -> void:
	var flags := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) if typeof(a[Mesh.ARRAY_CUSTOM0]) != TYPE_NIL else 0
	to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)


## Do its parts bend across a joint? Then on a skeleton each point hangs on two bones, and stands where it does at rest.
func bends() -> bool:
	return not arrays.is_empty() and typeof(arrays[Mesh.ARRAY_CUSTOM0]) != TYPE_NIL


## The arrays for a skeleton. What bends says in CUSTOM0 which second bone has it and by how much (the shader reads that for a
## herd): here it becomes two bones with their weights, and every point goes from its bone's space to where it is at rest, which
## is one for both. `rest` is where each bone is then (m); CreatureRig hands its bones over to match.
static func skin_arrays(a: Array, rest: PackedVector3Array) -> Array:
	if typeof(a[Mesh.ARRAY_CUSTOM0]) == TYPE_NIL:
		return a
	var out := a.duplicate()
	var vs := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var cu: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
	var bi := PackedInt32Array()
	var bw := PackedFloat32Array()
	bi.resize(vs.size() * 4)
	bw.resize(vs.size() * 4)
	for i in vs.size():
		var b := int(uv2[i].x + 0.5)
		var to := cu[i * 4 + 3]
		var share := clampf(fposmod(to + 0.0005, 1.0) / 0.96, 0.0, 1.0)      # (as creature_body.gdshaderinc has it)
		if share < 0.01:
			share = 0.0
		vs[i] += rest[b]
		bi[i * 4] = b
		bi[i * 4 + 1] = int(to + 0.0005) if share > 0.0 else b
		bw[i * 4] = 1.0 - share
		bw[i * 4 + 1] = share
	out[Mesh.ARRAY_VERTEX] = vs
	out[Mesh.ARRAY_BONES] = bi
	out[Mesh.ARRAY_WEIGHTS] = bw
	return out


## The mesh for one animal on a skeleton (CreatureRig).
func skin_mesh() -> ArrayMesh:
	if takes_turns:
		_turn.lock()
	if not is_instance_valid(_skin):
		var made := ArrayMesh.new()
		var rest := CreatureMotion.new(spec).rest_m() if bends() else PackedVector3Array()
		_add(made, skin_arrays(arrays, rest))
		_skin_mat = _material(false)
		made.surface_set_material(0, _skin_mat)
		if not veil.is_empty():
			_add(made, skin_arrays(veil, rest))
			made.surface_set_material(1, _material(false, true))
		made.custom_aabb = bounds.grow(0.9)
		_skin = made
	var out := _skin
	if takes_turns:
		_turn.unlock()
	return out


## The same mesh for a MultiMesh of many (CreatureCrowd).
func crowd_mesh() -> ArrayMesh:
	if takes_turns:
		_turn.lock()
	if not is_instance_valid(_crowd):
		var made := ArrayMesh.new()             # whole before anyone else can see it (DungeonBestiary.warm runs on a worker)
		for a0: Array in [arrays] + ([veil] if not veil.is_empty() else []):
			var a := a0.duplicate()
			a[Mesh.ARRAY_BONES] = null
			a[Mesh.ARRAY_WEIGHTS] = null
			_add(made, a)
		made.custom_aabb = bounds.grow(0.9)
		_crowd_mat = _material(true)
		made.surface_set_material(0, _crowd_mat)
		if not veil.is_empty():
			made.surface_set_material(1, _material(true, true))
		_crowd = made
	var out := _crowd
	if takes_turns:
		_turn.unlock()
	return out


## The same for a frame, which does not stand still for it: null while a worker has the model.
func crowd_mesh_if_free() -> ArrayMesh:
	if not takes_turns:
		return crowd_mesh()
	if not _turn.try_lock():
		return null
	var out := crowd_mesh()
	_turn.unlock()
	return out


func triangles() -> int:
	return ((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() + ((veil[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if not veil.is_empty() else 0)) / 3
