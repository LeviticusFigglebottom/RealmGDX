class_name CreatureLibrary
extends RefCounted
## Built creatures, shared and cached: get_model("horse", ["riding_tack"]). A model already baked for the game and
## still matching its data loads in a millisecond or two; anything else (a mod pack's species, data being edited) is
## built here from its JSON. `warm()` builds or loads on a worker thread ahead of need.

const VERSION := 6
const SAMPLES := 32
const BAKED := "res://creatures/baked"
const KINDS := {"matte": 0, "coat": 1, "hair": 2, "leather": 3, "metal": 4, "eye": 5, "glow": 6, "cloth": 7, "veil": 8, "slime": 9, "flame": 10,
	"water": 11, "leaf": 12, "scale": 13, "membrane": 14, "chitin": 15, "air": 16, "ember": 17, "crystal": 18, "stone": 19}
const VEILS := {"veil": true, "slime": true, "water": true, "air": true}      # one sees through these: a surface of their own
const MAX_CLIPS := 31            # a bit each in the shader's masks, and two in the row of a body (CreatureCrowd.row)

static var use_baked := true
static var _models: Dictionary = {}
static var _specs: Dictionary = {}
static var _lock := Mutex.new()       # the two tables: held for a moment only, every frame asks spec_of
static var _making := Mutex.new()     # one model is loaded or built at a time (seconds, for one that is not baked). Taken before _lock, never after
static var built := 0                 # models built from JSON this run (telemetry, tests)


static func key_of(id: String, outfits: Array = []) -> String:
	var k := id
	for o: Variant in outfits:
		k += "+" + String(o)
	return k


static func baked_path(key: String) -> String:
	return BAKED.path_join(key.replace("+", "_") + ".res")


static func clear_cache() -> void:
	_lock.lock()
	_models.clear()
	_specs.clear()
	CreatureSpec.clear_cache()
	_lock.unlock()


static func spec_of(id: String, outfits: Array = []) -> Dictionary:
	var k := key_of(id, outfits)
	_lock.lock()                      # the same thread may hold it already (get_model): a Mutex here counts
	if not _specs.has(k):
		_specs[k] = CreatureSpec.dressed(id, outfits)
	var d := _specs[k] as Dictionary
	if d.is_empty():
		_specs.erase(k)                # its folder may be told of later (CreatureSpec.add_dir)
	_lock.unlock()
	return d


## Whether there is such a species (game data or a mod pack).
static func has(id: String) -> bool:
	return not spec_of(id).is_empty()


## The baked models that no longer match their data, or are not there: the game would build each of them while it is played, seconds long
## (tools/creatures/check_bakes.gd asks before a package is made).
static func stale_bakes(ids: Array = CreatureSpec.species_ids()) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in ids:
		for outfits: Array in [[]] + (CreatureSpec.load_species(id).get("outfits", []) as Array).map(func(o: Variant) -> Array: return [o]):
			var path := baked_path(key_of(id, outfits))
			var b := (ResourceLoader.load(path) as CreatureModel) if ResourceLoader.exists(path) else null
			if b == null or b.source != source_hash(spec_of(id, outfits)):
				out.append(key_of(id, outfits))
	return out


static func source_hash(spec: Dictionary) -> int:
	return hash(JSON.stringify(spec, "", true) + "|v%d" % VERSION)


static func get_model(id: String, outfits: Array = []) -> CreatureModel:
	var k := key_of(id, outfits)
	var m := _made(k)
	if is_instance_valid(m):
		return m
	_making.lock()
	m = _made(k)                      # another may have made it meanwhile
	if not is_instance_valid(m):
		var spec := spec_of(id, outfits)
		if spec.is_empty():
			push_error("CreatureLibrary: no creature %s" % id)
		else:
			var src := source_hash(spec)
			var path := baked_path(k)
			if use_baked and ResourceLoader.exists(path):
				var b := ResourceLoader.load(path) as CreatureModel
				if is_instance_valid(b) and b.source == src:
					m = b
			if not is_instance_valid(m):
				m = build(k, spec)
				m.source = src
				built += 1
			m.spec = spec
			_lock.lock()
			_models[k] = m
			_lock.unlock()
	_making.unlock()
	return m


static func _made(k: String) -> CreatureModel:
	_lock.lock()
	var m: CreatureModel = _models.get(k)
	_lock.unlock()
	return m


## Loads or builds [[id, outfits], ...] on a worker thread.
static func warm(list: Array) -> int:
	return WorkerThreadPool.add_task(func() -> void:
		for e: Array in list:
			CreatureLibrary.get_model(String(e[0]), e[1] if e.size() > 1 else []), false, "creatures")


static func build(k: String, spec: Dictionary) -> CreatureModel:
	var out := CreatureModel.new()
	out.key = k
	var cm := CreatureMesh.new(spec)
	out.arrays = cm.arrays(KINDS, 0)
	out.veil = cm.arrays(KINDS, 1)
	if out.arrays.is_empty():                 # nothing solid in it at all
		out.arrays = out.veil
		out.veil = []
	out.size = cm.size
	out.bounds = cm.bounds()
	out.bone_count = cm.bones.size()
	for c: Variant in (spec.get("coats", {"plain": {}}) as Dictionary):
		out.coats.append(String(c))
		out.pixels.append(CreaturePainter.paint(cm, String(c)).save_png_to_buffer())
	var mo := CreatureMotion.new(spec)
	if mo.clip_list.size() > MAX_CLIPS:
		push_error("CreatureLibrary: %s has more than %d clips" % [k, MAX_CLIPS])
	var rows := PackedFloat32Array()
	for c in mo.clip_list:
		out.clip_names.append(c.name)
		if c.loop:
			out.clip_loop |= 1 << c.index
		for i in SAMPLES:
			mo.begin()
			mo.add(c, float(i) / float(SAMPLES if c.loop else SAMPLES - 1))
			mo.solve()
			for x in mo.xf:
				rows.append_array(PackedFloat32Array([x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x,
					x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z]))
	var im := Image.create_from_data(out.bone_count * 3, mo.clip_list.size() * SAMPLES, false, Image.FORMAT_RGBAF, rows.to_byte_array())
	im.convert(Image.FORMAT_RGBAH)
	out.clip_rows = im.get_data()
	return out
