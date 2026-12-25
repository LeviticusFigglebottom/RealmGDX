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
	return FORMS.any(func(f: GDScript) -> bool: return (f.get_script_constant_map()["IDS"] as Array).has(id))


static func ids() -> Array[String]:
	var out: Array[String] = []
	for f: GDScript in FORMS:
		for id: Variant in f.get_script_constant_map()["IDS"]:
			out.append(String(id))
	return out


## Call once on the main thread before a worker asks (it reads files).
static func groups() -> Dictionary:
	_lock.lock()
	if _groups.is_empty():
		var base: Dictionary = (preload("res://world/nature/plant_meshes.gd").palette()["pieces"] as Dictionary).duplicate()
		var raw: Variant = ThemeData.load_json("lands/" + PALETTE_REL)
		base.merge((raw as Dictionary).get("pieces", {}) if raw is Dictionary else {}, true)
		_groups = base
	_lock.unlock()
	return _groups


## {arrays, glow?, solids, water: PackedVector3Array, trees} of one form; {} when nobody has built it. `ground`: (x, z) of the form
## -> height over its own spot.
static func make(id: String, key: int, ground := Callable(), level := 0) -> Dictionary:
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
	return {}
