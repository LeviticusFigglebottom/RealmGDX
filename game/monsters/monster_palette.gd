class_name MonsterPalette
extends RefCounted
## Unified 8-bit voxel palette (`<= 255` entries) for M5 Bestiary v1 rigs, human scale reference,
## and live MatterSim arenas. Cleanly scoped without clashing with `VoxelPalette`.
## Loads creature-specific palette groups from `data/monsters/palette.json` (`MonsterData.palette_groups`)
## and appends canonical shared/human-scale groups.

enum Surface { MATTE, LEAF, STONE, WOOD, METAL, GLASS, SOIL, CLOTH, SKIN, MUD, GRASS, HANG, SEEP }

const SURFACE_BY_NAME := {
	"MATTE": Surface.MATTE,
	"LEAF": Surface.LEAF,
	"STONE": Surface.STONE,
	"WOOD": Surface.WOOD,
	"METAL": Surface.METAL,
	"GLASS": Surface.GLASS,
	"SOIL": Surface.SOIL,
	"CLOTH": Surface.CLOTH,
	"SKIN": Surface.SKIN,
	"MUD": Surface.MUD,
	"GRASS": Surface.GRASS,
	"HANG": Surface.HANG,
	"SEEP": Surface.SEEP,
}

const LIGHT := Vector3(-0.35, 0.75, 0.55)

const MONSTER_DATA_GROUPS: Array[String] = [
	"wolfgrey",
	"wolfcream",
	"silk",
	"wyvernred",
	"drakegold",
	"magmaglow",
	"ecto",
	"ghostlight",
	"horn",
	"gore",
	"ember",
]

var groups: Dictionary = {}
var _entries: Array = [null] # index 0 = air; entries = [Color linear, sway, glow, surface]
var _data: Dictionary = {}   # the species' own groups (data/monsters/palette.json), added when a body asks (ensure)
var _base := 0               # entries of the shared groups; what a body added is dropped before the next (reset_added)
var _added: Array[StringName] = []


func _init(data_palette_groups: Dictionary = {}) -> void:
	_add(&"stone", ["#6c6860", "#5c5854", "#807870", "#75706a"], 0.0, false, Surface.STONE)
	_add(&"dstone", ["#4c4844", "#54504a", "#3a3632"], 0.0, false, Surface.STONE)
	_add(&"dcobble", ["#53504a", "#46443f", "#3a3936", "#615d56"], 0.0, false, Surface.STONE)
	_add(&"dirt", ["#6b4a2b", "#5c3f24", "#7a5533", "#4f3720"], 0.0, false, Surface.SOIL)
	_add(&"wood", ["#6a4628", "#5a3c22", "#4a3018"], 0.0, false, Surface.WOOD)
	_add(&"plank", ["#86603c", "#7a5534", "#6c4a2c", "#543820"], 0.0, false, Surface.WOOD)
	_add(&"thatch", ["#b4924a", "#a08038", "#8c6c2c", "#725620"], 0.0, false, Surface.CLOTH)
	_add(&"straw", ["#c4a256", "#b08e44", "#9c7c38", "#86682e"], 0.0, false, Surface.CLOTH)
	_add(&"iron", ["#5a5c60", "#4a4a4c", "#3a3a3c", "#262628"], 0.0, false, Surface.METAL)
	_add(&"gold", ["#f8e08a", "#e0b840", "#b08a22", "#7a5414"], 0.0, false, Surface.METAL)
	_add(&"lamp", ["#ffe08a", "#ffb84c"], 0.0, true, Surface.GLASS)
	_add(&"dark", ["#1c140c"], 0.0, false, Surface.MATTE)
	_add(&"black", ["#2e2824", "#221e1a", "#171412"], 0.0, false, Surface.CLOTH)
	_add(&"white", ["#ece4d4", "#d2c8b6", "#b4aa98"], 0.0, false, Surface.CLOTH)
	_add(&"moss", ["#567a2e", "#4a6a28", "#3c5a22"], 0.0, false, Surface.GRASS)
	_add(&"grass", ["#66882f", "#5c7c2c", "#4f6e26", "#739436"], 0.0, false, Surface.GRASS)

	_add(&"skin", ["#ecc29e", "#d6a47e", "#b88462", "#93644a"], 0.0, false, Surface.SKIN)
	_add(&"hair", ["#7a4e2a", "#5e3a1e", "#432914"], 0.0, false, Surface.CLOTH)
	_add(&"tunic", ["#6a9aa0", "#46797f", "#30585e"], 0.0, false, Surface.CLOTH)
	_add(&"belt", ["#5a3a1e", "#40281a"], 0.0, false, Surface.WOOD)
	_add(&"trous", ["#76603e", "#5e4a30", "#463722"], 0.0, false, Surface.CLOTH)
	_add(&"boot", ["#4e3622", "#3a2818", "#2a1c10"], 0.0, false, Surface.WOOD)
	_add(&"eye", ["#24384e", "#f2ece0"], 0.0, false, Surface.GLASS)
	_add(&"leather", ["#7a5236", "#62402a", "#4a301e", "#342014"], 0.0, false, Surface.WOOD)
	_add(&"rope", ["#a08a5c", "#8c7850"], 0.0, false, Surface.CLOTH)
	_add(&"linen", ["#e2d6ba", "#c8b996", "#a69676", "#827458"], 0.0, false, Surface.CLOTH)
	_add(&"damask", ["#84402e", "#6c2e36", "#56222a", "#3e161c"], 0.0, false, Surface.CLOTH)

	_add(&"goblin", ["#8aa850", "#76943f", "#627e33", "#4c6428"], 0.0, false, Surface.SKIN)
	_add(&"gobeye", ["#f5dd4a", "#d8b422"], 0.0, true, Surface.GLASS)
	_add(&"bone", ["#e2dcc6", "#c4bca4", "#9c9480", "#766e5e"], 0.0, false, Surface.STONE)
	_add(&"rag", ["#5a5446", "#46402f", "#33301f", "#24221a"], 0.0, false, Surface.CLOTH)
	_add(&"rust", ["#6a3e28", "#543222", "#3e261c"], 0.0, false, Surface.METAL)
	_add(&"spider", ["#463a30", "#352b23", "#261f19", "#181310"], 0.0, false, Surface.SKIN)
	_add(&"spidermark", ["#b8a274", "#8e7a56"], 0.0, false, Surface.SKIN)
	_add(&"spidereye", ["#ff3824", "#b81e12"], 0.0, true, Surface.GLASS)
	_add(&"chitin", ["#3a3028", "#2a221c", "#1a1511"], 0.0, false, Surface.STONE)
	_add(&"ratbelly", ["#b0a290", "#968877", "#7c6f60"], 0.0, false, Surface.CLOTH)
	_add(&"batbone", ["#7c6258", "#624c44", "#483630"], 0.0, false, Surface.STONE)
	_add(&"membrane", ["#6a3228", "#52241c", "#3c1a14", "#28100c"], 0.0, false, Surface.SKIN)
	_add(&"pink", ["#d89290", "#b87476", "#92585c"], 0.0, false, Surface.SKIN)
	_add(&"stain", ["#521c14", "#3a1410"], 0.0, false, Surface.STONE)

	_add(&"ash", ["#6a6660", "#57534e", "#46423e"], 0.0, false, Surface.SOIL)
	_add(&"char", ["#2a201a", "#1c1612", "#120e0b"], 0.0, false, Surface.WOOD)
	_add(&"hot", ["#ff6a18", "#ff9a30", "#ffd060", "#fff0a0"], 0.0, true, Surface.MATTE)
	_add(&"holy", ["#f2e8c4", "#d8d0b0", "#b8b092"], 0.0, true, Surface.STONE)

	for gname: String in MONSTER_DATA_GROUPS:
		if data_palette_groups.has(gname) and typeof(data_palette_groups[gname]) == TYPE_DICTIONARY:
			var row: Dictionary = data_palette_groups[gname]
			var raw_hexes: Variant = row.get("hex", [])
			if typeof(raw_hexes) != TYPE_ARRAY or (raw_hexes as Array).is_empty():
				continue
			var valid_hexes: Array = []
			for h in (raw_hexes as Array):
				var hs := String(h)
				if Color.html_is_valid(hs):
					valid_hexes.append(hs)
			if valid_hexes.is_empty():
				continue
			var sw := float(row.get("sway", 0.0))
			var gl := bool(row.get("glow", false))
			var surf_str := String(row.get("surface", "MATTE"))
			var surf: int = SURFACE_BY_NAME.get(surf_str, Surface.MATTE)
			if gname == "silk":
				sw = 0.0
			_add(StringName(gname), valid_hexes, sw, gl, surf)

	if not groups.has(&"wolfgrey"):
		_add(&"wolfgrey", ["#9a9286", "#80786c", "#665e54", "#4c463e", "#36312b"], 0.0, false, Surface.CLOTH)
	if not groups.has(&"wolfcream"):
		_add(&"wolfcream", ["#d8ccb4", "#bcae94", "#9e9078"], 0.0, false, Surface.CLOTH)
	if not groups.has(&"silk"):
		_add(&"silk", ["#eeeae0", "#d8d4c8", "#bcb8ac"], 0.0, false, Surface.CLOTH)
	if not groups.has(&"wyvernred"):
		_add(&"wyvernred", ["#b4503a", "#94402e", "#743022", "#542218"], 0.0, false, Surface.SKIN)
	if not groups.has(&"drakegold"):
		_add(&"drakegold", ["#d8a040", "#b88430", "#946824"], 0.0, false, Surface.METAL)
	if not groups.has(&"magmaglow"):
		_add(&"magmaglow", ["#ffb040", "#ff7a1c"], 0.0, true, Surface.MATTE)
	if not groups.has(&"ecto"):
		_add(&"ecto", ["#d8f4f0", "#b4e4dc", "#90d0c8"], 0.0, false, Surface.GLASS)
	if not groups.has(&"ghostlight"):
		_add(&"ghostlight", ["#c8ffd8", "#80f0b0"], 0.0, true, Surface.GLASS)
	if not groups.has(&"horn"):
		_add(&"horn", ["#8a7a62", "#6e604c", "#544838"], 0.0, false, Surface.STONE)
	if not groups.has(&"gore"):
		_add(&"gore", ["#6a1c18", "#501410", "#380d0a", "#260806"], 0.0, false, Surface.SEEP)
	if not groups.has(&"ember"):
		_add(&"ember", ["#ffb040", "#ff7424", "#c2400e"], 0.0, true, Surface.MATTE)

	_data = data_palette_groups
	_base = _entries.size()
	assert(_entries.size() <= 256, "MonsterPalette exceeded 8-bit 255-entry cap (%d)" % (_entries.size() - 1))


func _add(gname: StringName, hexes: Array, sway := 0.0, glow := false, surf := Surface.MATTE) -> void:
	if groups.has(gname) or hexes.is_empty():
		return
	var ids: Array[int] = []
	for h in hexes:
		if _entries.size() >= 256:
			push_error("MonsterPalette: 255-entry cap reached while adding %s" % String(gname))
			break
		var hs := String(h)
		if not Color.html_is_valid(hs):
			continue
		_entries.append([Color.html(hs).srgb_to_linear(), sway, glow, surf])
		ids.append(_entries.size() - 1)
	if not ids.is_empty():
		groups[gname] = ids


## Drops the groups earlier bodies added: a volume keeps the colours it was given (apply_to copies them).
func reset_added() -> void:
	for g: StringName in _added:
		groups.erase(g)
	_added.clear()
	_entries.resize(_base)


## Makes group `gname` one of this palette's, from the species data or from `hexes` when it has none. False: unknown.
func ensure(gname: StringName, hexes: Array = []) -> bool:
	if groups.has(gname):
		return true
	var row: Variant = _data.get(String(gname), null)
	if row is Dictionary:
		_add(gname, (row as Dictionary).get("hex", []), 0.0, bool((row as Dictionary).get("glow", false)),
			int(SURFACE_BY_NAME.get(String((row as Dictionary).get("surface", "MATTE")), Surface.MATTE)))
	else:
		_add(gname, hexes)
	if groups.has(gname):
		_added.append(gname)
	return groups.has(gname)


func entry_count() -> int:
	return _entries.size() - 1


func has_group(gname: StringName) -> bool:
	return groups.has(gname)


func ids_of(gname: StringName) -> PackedInt32Array:
	var out := PackedInt32Array()
	if groups.has(gname):
		for id: int in groups[gname]:
			out.append(id)
	return out


func apply_to(vol: VoxelVolume) -> void:
	if vol == null:
		return
	for i in range(1, _entries.size()):
		var e: Array = _entries[i]
		vol.set_palette_entry(i, e[0], e[1], e[2])
		vol.set_palette_surface(i, e[3])


func _group_or_fallback(gname: StringName) -> Array:
	if groups.has(gname):
		var g: Array = groups[gname]
		if not g.is_empty():
			return g
	if groups.has(&"stone"):
		return groups[&"stone"]
	return [1]


func shade_index(n: Vector3, gname: StringName) -> int:
	var g := _group_or_fallback(gname)
	var d := n.normalized().dot(LIGHT.normalized()) if n.is_finite() else 0.0
	var s := 0 if d > 0.5 else (1 if d > 0.1 else (2 if d > -0.3 else 3))
	return mini(s, g.size() - 1)


func voxel_id(gname: StringName, shade: int) -> int:
	var g := _group_or_fallback(gname)
	return int(g[clampi(shade, 0, g.size() - 1)])


func pick(gname: StringName, x: int, y: int, z: int) -> int:
	var g := _group_or_fallback(gname)
	var idx := int(VoxelVolume.hash3(x * 7 + 3, y * 13 + 1, z * 5 + 9) * g.size())
	return int(g[clampi(idx, 0, g.size() - 1)])
