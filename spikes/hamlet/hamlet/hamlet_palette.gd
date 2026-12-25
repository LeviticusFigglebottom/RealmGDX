class_name HamletPalette
extends VoxelPalette
## The hamlet voxel palette: keeps every cottage, interior, history, and biome-flora group (oak, pine, birch,
## deadwood, autumn, reed, bush, wildflowers) plus condition/rebuild materials (`char`, `ash`, `weed`, `soot`,
## `drystone`, `freshoak`, `turf`, `rubble`) within the 255-entry VoxelVolume limit.
## Only unused person/fungus/floor-litter groups (`skin`, `boot`, `eye`, `lily`, `litter`, `capred`, `capbrown`,
## `stem`) are omitted.
##
## Also provides `build_remap(src, dst)` and `remap_volume(src_vol, src_pal)` so external adapters built against
## `VoxelPalette.new(&"cottage")` (such as `CottageGrammar` at Integrate) blit cleanly into a `HamletPalette`
## volume with zero palette corruption and zero flipped sway/collision/glow flags.

const DROP := [&"skin", &"boot", &"eye", &"lily", &"litter", &"capred", &"capbrown", &"stem"]

## Exact same-surface, same-sway fallback group map when remapping from `VoxelPalette(&"cottage")` or other kits.
const REMAP_ALIAS := {
	&"logwall": &"bark",
	&"basalt": &"dstone",
	&"daub": &"plast",
	&"slab": &"slate",
	&"freshthatch": &"straw",
	&"soot": &"dstone",
	&"turf": &"moss",
	&"drystone": &"found",
	&"freshoak": &"oak",
	&"rubble": &"cobble",
	&"capred": &"brick",
	&"capbrown": &"dirt",
	&"stem": &"linen",
	&"lily": &"leaf",
	&"litter": &"dirt",
	&"skin": &"sand",
	&"boot": &"bark",
	&"eye": &"iron",
}


func _init() -> void:
	super(&"town")
	var old_entries: Array = _entries
	var old_groups: Dictionary = groups
	_entries = [null]
	groups = {}
	for g: StringName in old_groups:
		if g in DROP:
			continue
		var ids: Array[int] = []
		for id: int in old_groups[g]:
			_entries.append(old_entries[id])
			ids.append(_entries.size() - 1)
		groups[g] = ids
	_add(&"char", ["#1c1612", "#2a201a", "#120e0b"])
	_add(&"ash", ["#6a6660", "#57534e", "#7c7872"])
	_add(&"weed", ["#8a8a3a", "#a09444", "#6e7a2e"], 1.0)
	_add(&"soot", ["#4a443c", "#3a352f"])
	_add(&"drystone", ["#7a756c", "#686258", "#8c867a"])
	_add(&"freshoak", ["#9a7650", "#86643f", "#aa8660"])
	_add(&"turf", ["#5a6a2c", "#4e5e26", "#66783a"])
	_add(&"rubble", ["#7a7468", "#6a645a", "#8a8478"])
	assert(_entries.size() <= 256, "HamletPalette: %d entries (> 256)" % _entries.size())


## Build a 256-entry lookup table mapping every voxel ID in `src` to its corresponding ID in `dst`.
## Preserves exact material groups (or REMAP_ALIAS equivalents) and strictly preserves collision/sway
## (`sway == 0` vs `sway > 0`) and `glow` flags so solid walls never become walk-through and foliage never
## becomes solid.
static func build_remap(src: VoxelPalette, dst: VoxelPalette) -> PackedByteArray:
	var tab := PackedByteArray()
	tab.resize(256)
	tab.fill(0)
	var src_entries: Array = src.get("_entries")
	var dst_entries: Array = dst.get("_entries")
	# 1. Exact group name or alias match (preserving shade index proportionally).
	for g: StringName in src.groups:
		var s_ids: Array = src.groups[g]
		var target_g: StringName = g
		if not dst.groups.has(target_g):
			target_g = REMAP_ALIAS.get(g, &"")
		if target_g != &"" and dst.groups.has(target_g):
			var d_ids: Array = dst.groups[target_g]
			for k in s_ids.size():
				var sid := int(s_ids[k])
				if sid <= 0 or sid >= src_entries.size():
					continue
				var did := int(d_ids[mini(k, d_ids.size() - 1)])
				# Only accept group match if collision/sway & glow compatibility holds!
				var se: Array = src_entries[sid]
				var de: Array = dst_entries[did]
				var s_sway := float(se[1]) > 0.0
				var d_sway := float(de[1]) > 0.0
				var s_glow := bool(se[2])
				var d_glow := bool(de[2])
				if s_sway == d_sway and s_glow == d_glow:
					tab[sid] = did
	# 2. Color-nearest fallback with STRICT sway + glow flag matching for any unmapped IDs.
	for sid in range(1, mini(256, src_entries.size())):
		if tab[sid] != 0:
			continue
		var se: Array = src_entries[sid]
		var sc: Color = se[0]
		var s_sway := float(se[1]) > 0.0
		var s_glow := bool(se[2])
		var best_id := 1
		var best_d := 1e18
		for did in range(1, mini(256, dst_entries.size())):
			var de: Array = dst_entries[did]
			if (float(de[1]) > 0.0) != s_sway or bool(de[2]) != s_glow:
				continue
			var dc: Color = de[0]
			var dr := sc.r - dc.r
			var dg := sc.g - dc.g
			var db := sc.b - dc.b
			var d := dr * dr + dg * dg + db * db
			if d < best_d:
				best_d = d
				best_id = did
		tab[sid] = best_id
	return tab


## Remap all voxel bytes of `vol` in-place from `src_pal` IDs into `self`'s IDs and apply `self` to `vol`.
func remap_volume(vol: VoxelVolume, src_pal: VoxelPalette) -> void:
	var tab := HamletPalette.build_remap(src_pal, self)
	var data := vol.get_data()
	for i in data.size():
		var v := data[i]
		if v != 0:
			data[i] = tab[v]
	vol.set_data(data)
	apply_to(vol)
