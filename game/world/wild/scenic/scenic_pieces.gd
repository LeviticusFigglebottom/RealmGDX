class_name ScenicPieces
extends RefCounted
## The forms of the scenic places (data/surfacing/scenic.json `form`), by id without "sc:". Four files of them, so that
## four hands could work side by side; each says which it holds (`IDS`). Pure of seed and ground: any thread.

const FORMS := [preload("res://world/wild/scenic/scenic_forms_a.gd"), preload("res://world/wild/scenic/scenic_forms_b.gd"),
	preload("res://world/wild/scenic/scenic_forms_c.gd"), preload("res://world/wild/scenic/scenic_forms_d.gd")]
const PALETTE_REL := "scenic_palette.json"

static var _groups: Dictionary = {}
static var _lock := Mutex.new()


static func has(id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return FORMS.any(func(f: GDScript) -> bool: return (f.get_script_constant_map()["IDS"] as Array).has(id))


static func ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "scenic_pieces.gd ids:20")
	for f: GDScript in FORMS:
		for id: Variant in f.get_script_constant_map()["IDS"]:
			out.append(String(id))
	zzt = LoadTrace.zz(zzt, "scenic_pieces.gd ids:23")
	return out


## Call once on the main thread before a worker asks (it reads files).
static func groups() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_lock.lock()
	zzt = LoadTrace.zz(zzt, "scenic_pieces.gd groups:29")
	if _groups.is_empty():
		var base: Dictionary = (preload("res://world/nature/plant_meshes.gd").palette()["pieces"] as Dictionary).duplicate()
		var raw: Variant = ThemeData.load_json("lands/" + PALETTE_REL)
		base.merge((raw as Dictionary).get("pieces", {}) if raw is Dictionary else {}, true)
		_groups = base
	zzt = LoadTrace.zz(zzt, "scenic_pieces.gd groups:34")
	_lock.unlock()
	zzt = LoadTrace.zz(zzt, "scenic_pieces.gd groups:35")
	return _groups


## {arrays, glow?, solids, water: PackedVector3Array, trees} of one form; {} when nobody has built it. `ground`: (x, z) of the form
## -> height over its own spot.
static func make(id: String, key: int, ground := Callable(), level := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for f: GDScript in FORMS:
		if not (f.get_script_constant_map()["IDS"] as Array).has(id):
			continue
		var m: RefCounted = f.new()
		m.set(&"sd", key)
		m.set(&"lod", level)
		m.set(&"ground", ground)
		m.call(&"set_groups", groups())
		m.call(&"_" + id)
		var out: Dictionary = m.call(&"result")
		out["solids"] = m.get(&"solids")
		out["water"] = m.get(&"still")
		out["trees"] = m.get(&"trees")
		out["lost"] = m.get(&"lost")
		var ni: PackedInt32Array = m.get(&"night_ix")
		if not ni.is_empty():
			var na: Array = (out["arrays"] as Array).duplicate()
			na[Mesh.ARRAY_INDEX] = ni
			out["night"] = na
		return out
	zzt = LoadTrace.zz(zzt, "scenic_pieces.gd make:61")
	return {}
