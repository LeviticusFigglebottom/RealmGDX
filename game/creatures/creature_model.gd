class_name CreatureModel
extends Resource
## One built creature (a species in its outfits): mesh arrays, one painted image per coat, its clips sampled for
## crowds. Built by CreatureLibrary from the data; the game's own are kept built in res://creatures/baked
## (tools/creatures/bake_creatures.gd) and used while `source` still matches the data they came from.

@export var key := ""
@export var source := 0
@export var arrays: Array = []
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


func coat_index(coat: String) -> int:
	return maxi(0, coats.find(coat))


func clip_index(clip: String) -> int:
	return clip_names.find(clip)


func texture() -> Texture2DArray:
	if not is_instance_valid(_tex):
		var imgs: Array[Image] = []
		for p in pixels:
			var im := Image.new()
			im.load_png_from_buffer(p)
			im.convert(Image.FORMAT_RGBA8)
			im.generate_mipmaps()
			imgs.append(im)
		_tex = Texture2DArray.new()
		_tex.create_from_images(imgs)
	return _tex


func clip_image() -> Image:
	return Image.create_from_data(bone_count * 3, clip_names.size() * CreatureLibrary.SAMPLES, false, Image.FORMAT_RGBAH, clip_rows)


func _material(crowd: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://creatures/creature.gdshader")
	m.set_shader_parameter(&"coats", texture())
	m.set_shader_parameter(&"crowd", crowd)
	m.set_shader_parameter(&"crisp_cut", spec.has("stature"))      # a monster: far off, a cut hat left specks over the head
	m.set_shader_parameter(&"blood", Blood.colour_of(String(spec.get("id", ""))))
	for k: Variant in (spec.get("look", {}) as Dictionary):      # {"rim", "eye_shine"}: a beast of the dark woods
		m.set_shader_parameter(StringName(String(k)), float(spec["look"][k]))
	if crowd:
		m.set_shader_parameter(&"clip_tex", ImageTexture.create_from_image(clip_image()))
		m.set_shader_parameter(&"samples", CreatureLibrary.SAMPLES)
		m.set_shader_parameter(&"loop_mask", clip_loop)
	return m


## The mesh for one animal on a skeleton (CreatureRig).
func skin_mesh() -> ArrayMesh:
	if _skin == null:
		_skin = ArrayMesh.new()
		_skin.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_skin.custom_aabb = bounds.grow(0.9)
		_skin_mat = _material(false)
		_skin.surface_set_material(0, _skin_mat)
	return _skin


## The same mesh for a MultiMesh of many (CreatureCrowd).
func crowd_mesh() -> ArrayMesh:
	if not is_instance_valid(_crowd):
		var a := arrays.duplicate()
		a[Mesh.ARRAY_BONES] = null
		a[Mesh.ARRAY_WEIGHTS] = null
		var made := ArrayMesh.new()             # whole before anyone else can see it (DungeonBestiary.warm runs on a worker)
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		made.custom_aabb = bounds.grow(0.9)
		_crowd_mat = _material(true)
		made.surface_set_material(0, _crowd_mat)
		_crowd = made
	return _crowd


func triangles() -> int:
	return (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
