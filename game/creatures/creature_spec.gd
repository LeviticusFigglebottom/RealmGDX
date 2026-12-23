class_name CreatureSpec
extends RefCounted
## An animal as data: data/creatures/<id>.json (docs/prod/creatures/README.md has the format). A species is bones,
## parts (lofts, tubes, wraps) hung on them, a painted coat, legs and clips. Nothing in game/creatures knows a
## species by name; a mod pack adds one by putting a file in a folder it passes to add_dir().
##
## `extends` inherits another species: dictionaries merge key by key, lists of things that carry a `name` (bones,
## parts, legs) merge by name ("drop": true removes one), any other value replaces. Outfits (data/creatures/outfits/
## <id>.json: tack, packs, barding) add bones, parts, mats, colours and paint to any species whose bones and parts
## they name. Lengths are world voxels (1/16 m): x to the animal's left, y up from the ground, z forward.

const S := 1.0 / 16.0

static var _dirs: Array[String] = []
static var _cache: Dictionary = {}
## Workers read this too: a cache several threads write without a lock is freed twice or read half made.
static var _lock := Mutex.new()


## Another folder of species (and an outfits/ folder in it), searched before the game's own.
static func add_dir(path: String) -> void:
	if not _dirs.has(path):
		_dirs.push_front(path)
		_cache.clear()


static func remove_dir(path: String) -> void:
	_dirs.erase(path)
	_cache.clear()


static func clear_cache() -> void:
	_cache.clear()


static func _search() -> Array[String]:
	var out: Array[String] = _dirs.duplicate()
	out.append(DataRoot.dir().path_join("creatures"))
	return out


static func species_ids() -> Array[String]:
	var out: Array[String] = []
	for d in _search():
		for f in DataPacks.files_at(d):   # the folder after data packs (the plain listing when none is active)
			if f.ends_with(".json") and not out.has(f.get_basename()):
				out.append(f.get_basename())
	out.sort()
	return out


static func has_species(id: String) -> bool:
	return not load_species(id).is_empty()


static func _read(rel: String) -> Dictionary:
	for d in _search():
		var p := d.path_join(rel)
		# Data packs (lane c-packs): a file under the data root that a pack adds or changes is read merged.
		var layered := DataPacks.overlaid_rel(p)
		if layered != "":
			var merged: Variant = DataPacks.load_json(layered)
			if merged is Dictionary:
				return merged as Dictionary
			continue
		if FileAccess.file_exists(p):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
			if v is Dictionary:
				return v as Dictionary
			push_error("CreatureSpec: cannot parse %s" % p)
	return {}


## The species with everything it extends folded in (read-only, cached).
static func load_species(id: String) -> Dictionary:
	_lock.lock()
	var d := _species_locked(id)
	_lock.unlock()
	return d


static func _species_locked(id: String) -> Dictionary:
	var key := "s:" + id
	if not _cache.has(key):
		var d := _read(id + ".json")
		if d.has("extends"):
			var base := load_species(String(d["extends"])).duplicate(true)
			d = merge(base, d)
			d.erase("extends")
		_cache[key] = d
	return _cache[key] as Dictionary


static func load_outfit(id: String) -> Dictionary:
	var key := "o:" + id
	_lock.lock()
	if not _cache.has(key):
		_cache[key] = _read("outfits/" + id + ".json")
	var d := _cache[key] as Dictionary
	_lock.unlock()
	return d


## A species dressed in its outfits.
static func dressed(id: String, outfits: Array = []) -> Dictionary:
	var d := load_species(id)
	if d.is_empty():
		return d
	d = d.duplicate(true)
	for o: Variant in outfits:
		var od := load_outfit(String(o)).duplicate(true)
		if od.is_empty():
			push_error("CreatureSpec: no outfit %s" % str(o))
			continue
		var paint: Array = (d.get("paint", []) as Array) + (od.get("paint", []) as Array)
		od.erase("paint")
		od.erase("id")
		od.erase("doc")
		d = merge(d, od)
		d["paint"] = paint
	return d


static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	for k: Variant in b:
		var bv: Variant = b[k]
		if a.get(k) is Dictionary and bv is Dictionary:
			a[k] = merge(a[k] as Dictionary, bv as Dictionary)
		elif a.get(k) is Array and bv is Array and _named(bv as Array):
			a[k] = _merge_named(a[k] as Array, bv as Array)
		else:
			a[k] = bv
	return a


static func _named(l: Array) -> bool:
	for v: Variant in l:
		if not (v is Dictionary and (v as Dictionary).has("name")):
			return false
	return not l.is_empty()


static func _merge_named(a: Array, b: Array) -> Array:
	var out := a.duplicate()
	for bv: Dictionary in b:
		var at := -1
		for i in out.size():
			if out[i] is Dictionary and str((out[i] as Dictionary).get("name", "")) == str(bv["name"]):
				at = i
		if bool(bv.get("drop", false)):
			if at >= 0:
				out.remove_at(at)
		elif at >= 0:
			out[at] = merge((out[at] as Dictionary).duplicate(true), bv)
		else:
			out.append(bv)
	return out


static func v3(a: Variant, fallback := Vector3.ZERO) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


## A part's frame: origin, the direction it runs (`dir` degrees up from +z in the side plane), then `rot` (degrees).
## `on` gives both in the frame of another part, so an eye is placed on the head however the head is carried.
static func frame(spec: Dictionary, p: Dictionary) -> Dictionary:
	var a := deg_to_rad(float(p.get("dir", 0.0)))
	var b := Basis(Vector3(1, 0, 0), Vector3(0, cos(a), -sin(a)), Vector3(0, sin(a), cos(a)))
	if p.has("rot"):
		b = Basis.from_euler(v3(p["rot"]) * (PI / 180.0)) * b
	var o := v3(p.get("at"))
	if p.has("on"):
		for q: Dictionary in (spec.get("parts", []) as Array):
			if String(q["name"]) == String(p["on"]):
				var f := frame(spec, q)
				return {"o": (f["o"] as Vector3) + (f["b"] as Basis) * o, "b": (f["b"] as Basis) * b}
		push_error("CreatureSpec: %s is on '%s', which is not a part" % [p.get("name"), p["on"]])
	return {"o": o, "b": b}


## Bones with every `mirror` bone written out twice (`x_l` at +x, `x_r` at -x), the legs' bones among them
## ("fore_l0", "fore_l1" ...). Parents come before children.
static func bones(spec: Dictionary) -> Array[Dictionary]:
	var flat: Array[Dictionary] = []
	for b: Dictionary in (spec.get("bones", []) as Array):
		flat.append({"name": String(b["name"]), "parent": String(b.get("parent", "")), "at": frame(spec, b)["o"]})
		if bool(b.get("mirror", false)):
			var p: Vector3 = frame(spec, b)["o"]
			flat.append({"name": other(String(b["name"])), "parent": other(String(b.get("parent", ""))), "at": Vector3(-p.x, p.y, p.z)})
	for leg in legs(spec):
		var js: Array = leg["joints"]
		var parent := String(leg["parent"])
		for i in js.size() - 1:
			flat.append({"name": "%s%d" % [leg["name"], i], "parent": parent, "at": js[i]})
			parent = "%s%d" % [leg["name"], i]
	var out: Array[Dictionary] = []
	var have := {"": true}
	while not flat.is_empty():
		var rest: Array[Dictionary] = []
		for b in flat:
			if have.has(b["parent"]):
				out.append(b)
				have[b["name"]] = true
			else:
				rest.append(b)
		if rest.size() == flat.size():
			push_error("CreatureSpec: bone %s has no parent %s" % [flat[0]["name"], flat[0]["parent"]])
			break
		flat = rest
	return out


## Legs, mirrored out: {name, parent, joints: [Vector3 hip ... foot joint, sole], bend: [deg per joint], axis}.
static func legs(spec: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l: Dictionary in (spec.get("legs", []) as Array):
		for m: float in ([1.0, -1.0] if bool(l.get("mirror", false)) else [1.0]):
			var js: Array = []
			for j: Variant in (l["joints"] as Array):
				var p := v3(j)
				js.append(Vector3(p.x * m, p.y, p.z))
			var ax := v3(l.get("axis", [1, 0, 0])).normalized()
			out.append({"name": String(l["name"]) if m > 0 else other(String(l["name"])),
				"parent": String(l.get("parent", "")) if m > 0 else other(String(l.get("parent", ""))),
				"joints": js, "bend": l.get("bend", []), "glide": l.get("glide", 0.0), "axis": Vector3(ax.x, ax.y * m, ax.z * m)})
	return out


static func other(n: String) -> String:
	if n.ends_with("_l"):
		return n.substr(0, n.length() - 2) + "_r"
	# A leg bone "hind_l0" carries its index after the side.
	var i := n.rfind("_l")
	if i >= 0 and n.substr(i + 2).is_valid_int():
		return n.substr(0, i) + "_r" + n.substr(i + 2)
	return n
