class_name MatterRegistry
extends RefCounted
## The shared material registry for MatterSim, loaded from data (MAGIC.md §2, CRAFTING.md "THE registry").
##
## Load order (later rows add names; a patch never renames):
##   1. res://matter/data/base_materials.json      the base table (air = id 0, perf-calibrated wood/thatch/...)
##   2. data/magic/materials.json requested_base_links   key patches on base rows (iron.corrode_into = rust, ...)
##   3. data/crafting/materials.json               matter.{name, base, props, ref}; a row named like a base row
##                                                 with no `base` patches it (crafting `iron` -> melt 1538)
##   4. data/monsters/materials.json               every mon_* row not yet defined (crafting refs resolve here)
##   5. data/magic/materials.json materials        conjured stone, rime ice, ember motes, spring water, ...
## Then: fuel implies flame/smoke, unknown link names are dropped (warnings), string `shades` tokens become
## palette ids through base `_shade_groups`/`custom_shades`/`shade_fallback`.
##
## The same rows are readable by combat/crafting (`props(name)`), so one table serves world and gear
## (GAME_PLAN §4.6 "armour is MatterSim material data").
const DataRoot := preload("res://core/data_root.gd")

const BASE_PATH := "res://matter/data/base_materials.json"
## Keys MatterSim.define_material reads (gdx/src/matter_sim.cpp RD list + links + look).
const DEFINE_KEYS := ["name", "phase", "density", "viscosity", "slide", "heat_capacity", "conductivity", "spawn_temp",
	"emit_temp", "melt", "freeze", "boil", "condense", "ignite", "fuel", "burn_temp", "smoke_rate", "oxidizer",
	"electric", "power", "corrosive", "resist", "porosity", "hardness", "brittle", "sanctity", "lifetime", "glow_temp",
	"emission", "shades", "color", "style", "melt_into", "freeze_into", "boil_into", "condense_into", "burn_into",
	"flame", "smoke", "corrode_into", "spent_into", "fumes", "decay_into", "shatter_into"]
const LINK_KEYS := ["melt_into", "freeze_into", "boil_into", "condense_into", "burn_into", "flame", "smoke",
	"corrode_into", "spent_into", "fumes", "decay_into", "shatter_into"]
const MAX_MATERIALS := 255

var base: Dictionary = {}              # base_materials.json as loaded
var order: Array[String] = []          # material names in id order (air first)
var rows: Dictionary = {}              # name -> clean define_material dict
var meta: Dictionary = {}              # name -> {source, shade_groups, shade_custom, shade_token, school, kind, doc}
var warnings: PackedStringArray = []
var custom_ids: Dictionary = {}        # custom shade key -> PackedInt32Array (after define_into)


## Absolute path of the repo's data/ folder (outside res://).
static func data_root() -> String:
	return DataRoot.dir()


static func read_json(path: String) -> Variant:
	var p := path if path.begins_with("res://") or path.is_absolute_path() else data_root().path_join(path)
	if p != path and DataPacks.has_overlay(path):
		# A path under data/ that a theme override or a data pack touches: take the layered document
		# (docs/prod/packs/DESIGN.md). Everything else is read below exactly as before.
		var merged: Variant = DataPacks.load_json(path)
		if typeof(merged) == TYPE_NIL:
			push_error("MatterRegistry: cannot open %s" % p)
		return merged
	var f := FileAccess.open(p, FileAccess.READ)
	if not is_instance_valid(f):
		push_error("MatterRegistry: cannot open %s" % p)
		return null
	var j := JSON.new()
	if j.parse(f.get_as_text()) != OK:
		push_error("MatterRegistry: %s: %s at line %d" % [p, j.get_error_message(), j.get_error_line()])
		return null
	return j.data


## Loads every source. Returns self (chainable).
func load_all() -> MatterRegistry:
	base = read_json(BASE_PATH)
	for r: Dictionary in base.materials:
		_put(r, "base")
	var magic: Dictionary = _doc("magic/materials.json")
	var links: Dictionary = magic.get("requested_base_links", {})
	for n: String in links:
		if rows.has(n):
			for k: String in links[n]:
				rows[n][k] = links[n][k]
	var mons: Dictionary = (_doc("monsters/materials.json") as Dictionary).get("materials", {})
	var craft: Dictionary = _doc("crafting/materials.json")
	for c: Dictionary in craft.materials:
		var mt: Dictionary = c.get("matter", {})
		var n := String(mt.get("name", ""))
		if n == "":
			continue
		var r := {}
		if mt.has("ref"):
			var key := String(mt.ref).get_slice("#", 1)
			if not mons.has(key):
				warnings.append("crafting %s: ref %s not found" % [c.id, mt.ref])
				continue
			r = (mons[key] as Dictionary).duplicate(true)
		elif mt.has("base"):
			if not rows.has(mt.base) and mons.has(mt.base):
				_put(_with_name(mons[mt.base], mt.base), "monsters")
			if not rows.has(mt.base):
				warnings.append("crafting %s: base %s unknown" % [c.id, mt.base])
				continue
			r = (rows[mt.base] as Dictionary).duplicate(true)
		r.merge(mt.get("props", {}), true)
		r.name = n
		if rows.has(n) and not mt.has("base") and not mt.has("ref"):
			for k: String in r:   # patch a base row (crafting owns the numbers it states)
				rows[n][k] = r[k]
			meta[n].crafting = c.id
			_note_shades(n, r)
		elif not rows.has(n):
			_put(r, "crafting")
			meta[n].crafting = c.id
			meta[n].kind = String(c.get("kind", ""))
	for key: String in mons:
		if not rows.has(key):
			_put(_with_name(mons[key], key), "monsters")
	for r: Dictionary in magic.materials:
		if rows.has(r.name):
			warnings.append("magic material %s shadows an existing row; skipped" % str(r.name))
			continue
		_put(r, "magic")
	if not _core_only and _packs_touch_materials():
		_keep_core_ids()
	_finish()
	return self


const _MATERIAL_FILES := ["magic/materials.json", "monsters/materials.json", "crafting/materials.json"]
var _core_only := false   # read the three material files without any data pack (used by _keep_core_ids)


func _doc(rel: String) -> Variant:
	return DataRoot.load_core_json(rel) if _core_only else read_json(rel)


static func _packs_touch_materials() -> bool:
	for rel: String in _MATERIAL_FILES:
		if DataPacks.has_overlay(rel):
			return true
	return false


## A material's number is its place in `order`, and voxels are stored by number. With a data pack active, every
## material the game ships keeps the number it has without the pack; the pack's new materials follow. A pack
## cannot rename a shipped material out of existence either: it is put back as shipped.
func _keep_core_ids() -> void:
	var core := MatterRegistry.new()
	core._core_only = true
	core.load_all()
	var merged: Array[String] = []
	for n: String in core.order:
		if not rows.has(n):
			rows[n] = core.rows[n]
			meta[n] = core.meta[n]
			warnings.append("data pack: %s is a built-in material and stays" % n)
		merged.append(n)
	for n: String in order:
		if not core.rows.has(n):
			if merged.size() >= MAX_MATERIALS:
				warnings.append("material cap %d reached; %s dropped" % [MAX_MATERIALS, n])
				rows.erase(n)
				meta.erase(n)
				continue
			merged.append(n)
	order = merged


func _with_name(r: Dictionary, n: String) -> Dictionary:
	var d := r.duplicate(true)
	d.name = n
	return d


func _put(r: Dictionary, source: String) -> void:
	var n := String(r.name)
	if order.size() >= MAX_MATERIALS:
		warnings.append("material cap %d reached; %s dropped" % [MAX_MATERIALS, n])
		return
	var clean := {}
	for k: String in r:
		if k in DEFINE_KEYS:
			clean[k] = r[k]
	rows[n] = clean
	order.append(n)
	meta[n] = {source = source, school = r.get("_school", ""), doc = r.get("_doc", r.get("doc", "")),
		shade_groups = r.get("_shade_groups", []), shade_custom = r.get("_shade_custom", ""), shade_token = "",
		role_tags = r.get("role_tags", [])}
	_note_shades(n, r)


func _note_shades(n: String, r: Dictionary) -> void:
	if r.has("shades") and typeof(r.shades) == TYPE_STRING:
		meta[n].shade_token = r.shades
		rows[n].erase("shades")


func _finish() -> void:
	if order.is_empty() or order[0] != "air":
		warnings.append("air is not material 0")
	for n: String in order:
		var r: Dictionary = rows[n]
		if float(r.get("fuel", 0.0)) > 0.0 and not r.has("flame") and not r.has("smoke"):
			r.flame = "fire"
			r.smoke = "smoke"
		for k: String in LINK_KEYS:
			if r.has(k):
				var v := String(r[k])
				if v == "" or v == "none":
					continue
				if not rows.has(v):
					warnings.append("%s.%s = %s is not defined; dropped" % [n, k, v])
					r.erase(k)
		var cs: Dictionary = base.get("custom_shade_for", {})
		if cs.has(n) and str(meta[n].shade_custom) == "":
			meta[n].shade_custom = cs[n]
		if r.has("color") and typeof(r.color) == TYPE_STRING:
			r.color = Color.html(String(r.color))
		else:
			var cols: Dictionary = base.get("colors", {})
			var ph := String(r.get("phase", "solid"))
			var hexc: String = cols.get(n, cols.get("*" + ph, "")) if ph in ["liquid", "gas"] else cols.get(n, "")
			if hexc != "" and n != "air":
				r.color = Color.html(hexc)


## magic.fire_spread_rate (CONFIG_SCHEMA, owner decision 8) for a sim built from this registry: how readily built
## fuel (wood, thatch, cloth: any solid with fuel) catches from a burning neighbour. The ignition point above room
## temperature is divided by `rate` (2.0 catches at half the rise, 0.5 needs twice it); 1.0 changes nothing.
## Call before define_into.
func scale_fire_spread(rate: float, room_c := 20.0) -> void:
	rate = clampf(rate, 0.25, 2.0)
	if is_equal_approx(rate, 1.0):
		return
	for n: String in order:
		var r: Dictionary = rows[n]
		if float(r.get("fuel", 0.0)) > 0.0 and String(r.get("phase", "solid")) == "solid" and r.has("ignite"):
			r.ignite = room_c + (float(r.ignite) - room_c) / rate


func has(name: String) -> bool:
	return rows.has(name)


func id_of(name: String) -> int:
	return order.find(name)


## Merged define_material properties of a material (read-only copy; combat/crafting read gear stats here).
func props(name: String) -> Dictionary:
	return (rows.get(name, {}) as Dictionary).duplicate(true)


func count() -> int:
	return order.size()


# ------------------------------------------------------------------ defining into a sim

## Appends the registry's custom shade entries to `vol`'s palette after the kit's own ids. Returns
## {key: PackedInt32Array of ids}. Ids are allocated from the first id above every group of `pal`.
func add_custom_shades(pal: VoxelPalette, vol: VoxelVolume) -> Dictionary:
	var next := 1
	for g: StringName in pal.groups:
		for id: int in pal.groups[g]:
			next = maxi(next, id + 1)
	var out := {}
	var cs: Dictionary = base.get("custom_shades", {})
	for key: String in cs:
		if key == "doc":
			continue
		var e: Dictionary = cs[key]
		var ids := PackedInt32Array()
		for h: String in e.hex:
			if next > 255:
				warnings.append("palette full: custom shade %s truncated" % key)
				break
			if is_instance_valid(vol):
				vol.set_palette_entry(next, Color.html(h).srgb_to_linear(), 0.0, bool(e.get("glow", false)))
				vol.set_palette_surface(next, int(e.get("surface", 0)))
			ids.append(next)
			next += 1
		out[key] = ids
	return out


func _shade_ids(n: String, pal: VoxelPalette, custom: Dictionary) -> PackedInt32Array:
	var m: Dictionary = meta[n]
	var ids := PackedInt32Array()
	if str(m.shade_custom) != "" and custom.has(m.shade_custom) and not (custom[m.shade_custom] as PackedInt32Array).is_empty():
		return custom[m.shade_custom]
	for g: String in m.shade_groups:
		if pal.groups.has(StringName(g)):
			for id: int in pal.groups[StringName(g)]:
				ids.append(id)
			return ids
	var ph := String(rows[n].get("phase", "solid"))
	if ph == "liquid" or ph == "gas":
		return ids                         # fluids render through build_liquid_mesh/build_gas_mesh, not voxels
	var fb: Dictionary = base.get("shade_fallback", {})
	var kind: String = m.get("kind", "")
	var key := "*"
	if float(rows[n].get("electric", 0.0)) >= 0.5 or kind == "metal":
		key = "metal"
	elif float(rows[n].get("fuel", 0.0)) > 0.0 and float(rows[n].get("density", 1.0)) < 1.0:
		key = "wood"
	elif ph == "powder":
		key = "powder"
	for g: String in fb.get(key, fb["*"]):
		if pal.groups.has(StringName(g)):
			for id: int in pal.groups[StringName(g)]:
				ids.append(id)
			break
	return ids


## Defines every material into `sim` (a MatterSim), in id order, and links. `pal` resolves shades; `vol`
## (the sim's target volume, optional) receives the custom shade palette entries. Returns name -> id.
func define_into(sim: Object, pal: VoxelPalette, vol: VoxelVolume = null) -> Dictionary:
	var custom := add_custom_shades(pal, vol)
	custom_ids = custom
	var ids := {}
	for n: String in order:
		var d: Dictionary = (rows[n] as Dictionary).duplicate(true)
		var sh := _shade_ids(n, pal, custom)
		if not sh.is_empty():
			d.shades = sh
		var id: int = sim.define_material(d)
		ids[n] = id
	sim.link_materials()
	if custom.has("hot"):
		sim.set_hot_shades(custom.hot)
	return ids


## palette id -> material id for import_volume (256 entries; unlisted groups -> stone).
func palette_map(pal: VoxelPalette, ids: Dictionary) -> PackedInt32Array:
	var p2m := PackedInt32Array()
	p2m.resize(256)
	p2m.fill(int(ids.get("stone", 1)))
	p2m[0] = 0
	var map: Dictionary = base.get("palette_to_material", {})
	for matname: String in map:
		if matname == "doc" or not ids.has(matname):
			continue
		for g: String in map[matname]:
			if pal.groups.has(StringName(g)):
				for pid: int in pal.groups[StringName(g)]:
					p2m[pid] = ids[matname]
	for n: String in order:   # custom shades (ash, char, ice ...) map back to the material that owns them
		var key: String = meta[n].shade_custom
		if key != "" and custom_ids.has(key):
			for pid: int in custom_ids[key]:
				if p2m[pid] == int(ids.get("stone", 1)):
					p2m[pid] = ids[n]
	if custom_ids.has("hot"):
		for pid: int in custom_ids.hot:
			p2m[pid] = int(ids.get("char", ids.get("stone", 1)))
	return p2m
