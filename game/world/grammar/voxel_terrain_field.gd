class_name VoxelTerrainField
extends RefCounted
## The valley's voxel ground: the landscape builder's smooth design field turned into deliberate terraces of
## 0.25 m macro voxels (docs/VOXEL_WORLD_OVERHAUL_SPEC.md section 2).
##
## Pipeline (all deterministic, no RNG state; hashes only):
##   1. design grids at 1 m (height, road edge/bed/kind, river edge, slope), sampled on worker threads;
##   2. per 64 m tile: bilinear design values per 0.25 m cell, road beds cut flat, heights quantised with a
##      step that grows with slope (0.25 m meadow terraces, 0.5 m banks, 1 m+ cliff strata), then three
##      neighbour passes that remove every single-cell spike, pit, ridge and groove;
##   3. a material and shade per cell (2 m shade patches, never per-cell speckle).
## Heights are integers in units of 0.25 m. Thread model: every task writes only its own slot.

const CELL := 0.25
const INV_CELL := 4.0
const HALF := 256.0
const N := 2048                 # cells per axis
const TILE := 256               # cells per tile (64 m)
const TILES := 8
const TILE_M := 64.0
const DG := 513                 # design nodes per axis (1 m spacing)
const MARGIN := 4
const VERSION := 5
## The paved square of Belorgard: an ellipse (centre, radii in m) with a ragged rim. Roads into it are cobbled out
## to TOWN_R. Both are read by the site plan and the flora scatter too.
const SQUARE_C := Vector2(0.5, -7.0)
const SQUARE_R := Vector2(20.5, 17.5)
const TOWN_R := 62.0

## How a cell is drawn and walked on (tiles_r, cell_r; the kernel writes and reads the same numbers). Ask for the one that is meant: when
## natural ground came to bend, everything that had read "not 0" as a road took the whole land for one.
const LIES_STEPPED := 0                  # its own height: paving, pads, water
const LIES_WAY := 1                      # a way's smooth grade
const LIES_BENT := 2                     # natural ground on the bend (bend_nodes)
const LIES_BENT_ROCK := 3                # ... and bare rock, in planes

# Material ids (cell byte = id * 4 + shade).
## COBBLE / COBBLE_Z are setts with the long side along x / z; their shade is a state (0 plain, 1 wheel line,
## 2 mossy, 3 sooty) that voxel_terrain.gdshader draws. FLAG and KERB use state 2 for moss.
## WET is the dark spray-soaked rock beside the falls.
enum Mat { MEADOW, LUSH, DRY, FOREST, DIRT, RUT, VERGE, COBBLE, FLAG, GRAVEL, SAND, SILT, ROCK, SCREE, SOIL, STUBBLE, MUD, YARD, MOSS, COBBLE_Z, KERB, WET }

var landscape: ValleyLandscapeBuilder
var seed_val := 1
## The ground number these cells are made by (ValleySession.home_land_rev). Under SLOPES_REV they come out as they did before the natural
## slopes, to the last cell: heights, materials and road flags, and nothing bends.
var land_rev := NEWEST_REV
const SLOPES_REV := 2
const RACE_REV := 3                      # the mill race ends where the pond is deeper, the bank by the stone bridge falls evenly; the open country's dunes
const SPRAY_REV := 4                     # the wet rock by the falls has a ragged edge, the low bank of the pool is stone
const NEWEST_REV := 4                    # what a journey begun today stands on (ValleySession.GROUND_REV)
var water_level := -1.6

## Region paging (B1): the field's page. World x of cell 0 (and z); Belorgard's page is centred on the origin.
var x0 := -HALF
var z0 := -HALF
## The design grid: side, world position of its node 0, and the last sampling coordinate. Belorgard's grid stops at
## its border (samples clamp there); a region page's grid runs DESIGN_APRON nodes past it (RegionPageField).
var dg := DG
var dx0 := -HALF
var dz0 := -HALF
var d_max := 511.999
var design_i0 := 0                     # design columns to fill: all, or the few under a border strip
var design_i1 := 1 << 30
## Cells past the page's border, as the neighbour page has them: Vector2i(side x, side z) -> [heights, road flags],
## APRON cells deep (docs/slice/b1/PAGING.md). A side with no entry clamps, as a closed border always has.
const APRON := 24
var border := {}
## Region pages run their worker groups at low priority, so a page grows behind the game instead of over it.
var high_priority := true
var causeway_y := ValleyLandscapeBuilder.BRIDGE_END_Y   # a road's height where it skirts open water

var d_h := PackedFloat32Array()
var d_road := PackedFloat32Array()      # road edge distance (m), 99 = none near
var d_bed := PackedFloat32Array()       # road bed height at the nearest centreline point
var d_kind := PackedByteArray()         # road kind at the nearest road (1 highroad, 2 trail)
var d_river := PackedFloat32Array()     # river edge distance (m)
var d_slope := PackedFloat32Array()
var d_hw := PackedFloat32Array()        # half width of the nearest road (m)
var d_dir := PackedByteArray()          # 1 when the nearest road runs more along z than along x

var tiles_h: Array = []                 # TILES*TILES PackedInt32Array (TILE*TILE)
var tiles_m: Array = []                 # TILES*TILES PackedByteArray
## TILES*TILES PackedByteArray: 1 where the cell is road bed (or its 1.5 m shoulder) that the mesher draws as a
## smooth grade instead of 0.25 m stairs. Heights and collision are unchanged.
var tiles_r: Array = []
var min_h := 0.0
var max_h := 0.0
var build_ms := 0
var build_steps := {}              # design_ms, tiles_ms, bumps_ms of the last build
## Level pads under buildings and vignettes: [x, z, radius, height (m), material or -1, half x, half z]. A pad with
## half extents is a rectangle (radius is then unused). Given to build().
var pads: Array = []
var _tile_pads: Array = []
var _retold: Dictionary = {}            # B5: ground materials the active theme tells anew (ThemeTown.ground_mats); {} by default
## P1 perf: the cache file this field's tiles are ("ship:<name>" or "user:<name>"; "" uncached), and its shipped
## identity: the terrain mesh cache (VoxelOverworld) is keyed on them.
var source_key := ""
var ship_identity := ""

var _seg_a := PackedVector2Array()
var _seg_b := PackedVector2Array()
var _seg_hw := PackedFloat32Array()
var _seg_kind := PackedByteArray()
var _seg_ha := PackedFloat32Array()
var _seg_hb := PackedFloat32Array()



## Waits for a worker group. Belorgard builds on the main thread behind the loading card, which keeps drawing; a page
## builds on a worker and just waits.
func _wait_group(grp: int) -> void:
	if high_priority:
		LoadTrace.wait_group(grp)
	else:
		WorkerThreadPool.wait_for_group_task_completion(grp)


func build(p_landscape: ValleyLandscapeBuilder, p_seed: int, pad_list: Array = []) -> void:
	var t0 := Time.get_ticks_msec()
	landscape = p_landscape
	seed_val = p_seed
	land_rev = landscape.land_rev
	water_level = ValleyLandscapeBuilder.WATER_LEVEL
	_prepare_road_beds()
	_set_pads(pad_list)
	_retold = ThemeTown.ground_mats(Mat)
	# The field is a pure function of the seed, the pads and four scripts. It takes 8 to 10 s to compute and a
	# quarter of a second to read back, so it is kept on disk under a key made of exactly those inputs.
	var cache_path := _cache_path(pad_list)
	build_steps = {"cached": false}
	# P1 perf: on a miss, the copy shipped in the package for the default world (keyed by content, not scripts).
	var ship_id := _ship_identity(pad_list)
	ship_identity = ship_id
	source_key = "user:" + cache_path.get_file() if cache_path != "" else ""
	var shipped := _Shipped.find("field", ship_id) if cache_path != "" else ""
	if shipped != "" and (cache_path == "" or not FileAccess.file_exists(cache_path)) and _cache_read(shipped):
		build_steps["cached"] = true
		build_steps["shipped"] = true
		source_key = "ship:" + shipped.get_file()
	elif cache_path == "" or _Shipped.baking() or not _cache_read(cache_path):
		var t1 := Time.get_ticks_msec()
		_build_design_grids()
		build_steps["design_ms"] = Time.get_ticks_msec() - t1
		tiles_h.clear()
		tiles_m.clear()
		tiles_r.clear()
		tiles_h.resize(TILES * TILES)
		tiles_m.resize(TILES * TILES)
		tiles_r.resize(TILES * TILES)
		t1 = Time.get_ticks_msec()
		var grp := WorkerThreadPool.add_group_task(_tile_task, TILES * TILES, -1, true, "voxel terrain field")
		_wait_group(grp)
		build_steps["tiles_ms"] = Time.get_ticks_msec() - t1
		t1 = Time.get_ticks_msec()
		_fix_bumps()
		build_steps["bumps_ms"] = Time.get_ticks_msec() - t1
		if cache_path != "":
			_cache_write(cache_path)
			_Shipped.bake_copy("field", ship_id, cache_path)
	else:
		build_steps["cached"] = true
	var lo := 1 << 30
	var hi := -(1 << 30)
	for t in TILES * TILES:
		var arr: PackedInt32Array = tiles_h[t]
		for i in range(0, arr.size(), 37):
			lo = mini(lo, arr[i])
			hi = maxi(hi, arr[i])
	min_h = float(lo) * CELL - 1.0
	max_h = float(hi) * CELL + 1.0
	build_ms = Time.get_ticks_msec() - t0
	# P1 perf (round five, wave7 P24): the landscape owns this field, so a field that kept its landscape made a
	# reference cycle and every valley's landscape and field (about 158 MB) outlived the valley. It is only read
	# while building.
	landscape = null
	make_bends()


# ------------------------------------------------------------------ disk cache

const CACHE_DIR := "user://cache"
const _Shipped := preload("res://core/shipped_cache.gd")
const CACHE_PREFIX := "voxel_field_"
const CACHE_MAGIC := 0x56464C33         # "VFL3"
const CACHE_KEEP := 4                   # files kept (other worktrees and seeds share the folder)
const CACHE_INPUTS: Array[String] = [
	"res://world/grammar/voxel_terrain_field.gd", "res://scenes/valley/valley_landscape_builder.gd",
	"res://world/grammar/valley_site_plan.gd", "res://world/grammar/world_grammar.gd",
]

## "" when the cache cannot be trusted: neither a script's source nor its compiled tokens are readable, or the
## environment sets REALM_NO_FIELD_CACHE. The key also holds the engine version (b-load).
## What the field is made of, without the scripts that make it: the shipped copy's key.
func _ship_identity(pad_list: Array) -> String:
	return "%d|%s|%s%s" % [seed_val, String(landscape.biome_id), var_to_str(pad_list), _rev_key()]


## Every ground number has files of its own: a journey on ground 3 and a new one on ground 4 are open in one build, and with one key for both
## the second read the first one's cells.
func _rev_key() -> String:
	return ("|ground %d" % land_rev if land_rev >= SLOPES_REV else "|stepped") + ("" if grown_cliff or land_rev < SPRAY_REV else "|cliff in blocks") + ("" if rock_foot else "|loose foot") + ("" if green_shelf else "|bare shelf") + ("" if soft_pads else "|stepped pads")


func _cache_path(pad_list: Array) -> String:
	if OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(("engine %s|v%d\n" % [Engine.get_version_info().get("string", ""), VERSION]).to_utf8_buffer())
	for p: String in CACHE_INPUTS:
		var bytes := script_key_bytes(p)
		if bytes.size() < 64:
			return ""
		ctx.update(bytes)
	# A data pack or a non-default theme changes what is read here, so the one key function for design data,
	# ShippedCache.data_key(), joins the key then (docs/prod/packs/README.md "Caches"). As shipped the key is
	# what it was.
	if DataPacks.content_key() != "":
		ctx.update(("packs %s\n" % _Shipped.data_key()).to_utf8_buffer())
	ctx.update(("%d|%s|%s%s" % [seed_val, String(landscape.biome_id), var_to_str(pad_list), _rev_key()]).to_utf8_buffer())
	return "%s/%s%s.bin" % [CACHE_DIR, CACHE_PREFIX, ctx.finish().hex_encode().substr(0, 24)]


## What a cache key hashes for a script: its source, or in an exported build (scripts kept as binary tokens, no
## source) the compiled `.gdc` file, which changes exactly when the script does. Empty when neither is readable.
static func script_key_bytes(path: String) -> PackedByteArray:
	var sc := load(path) as GDScript
	if is_instance_valid(sc) and sc.source_code.length() >= 64:
		return sc.source_code.to_utf8_buffer()
	for alt: String in [path.get_basename() + ".gdc", path + "c"]:
		if FileAccess.file_exists(alt):
			var raw := FileAccess.get_file_as_bytes(alt)
			if raw.size() >= 64:
				var out := ("gdc|%s\n" % path.get_file()).to_utf8_buffer()
				out.append_array(raw)
				return out
	return PackedByteArray()


func _cache_floats() -> Array:
	return [d_h, d_road, d_bed, d_river, d_slope, d_hw]


func _cache_read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null or f.get_32() != CACHE_MAGIC:
		return false
	var want := DG * DG
	var fl: Array = []
	for k in 6:
		var a := f.get_buffer(want * 4).to_float32_array()
		if a.size() != want:
			return false
		fl.append(a)
	var kind := f.get_buffer(want)
	var dir := f.get_buffer(want)
	if kind.size() != want or dir.size() != want:
		return false
	var th: Array = []
	var tm: Array = []
	var tr: Array = []
	for t in TILES * TILES:
		var h := f.get_buffer(TILE * TILE * 4).to_int32_array()
		var m := f.get_buffer(TILE * TILE)
		var rf := f.get_buffer(TILE * TILE)
		if h.size() != TILE * TILE or m.size() != TILE * TILE or rf.size() != TILE * TILE:
			return false
		th.append(h)
		tm.append(m)
		tr.append(rf)
	if f.get_32() != CACHE_MAGIC:
		return false
	d_h = fl[0]
	d_road = fl[1]
	d_bed = fl[2]
	d_river = fl[3]
	d_slope = fl[4]
	d_hw = fl[5]
	d_kind = kind
	d_dir = dir
	tiles_h = th
	tiles_m = tm
	tiles_r = tr
	return true


## Written beside the final name and renamed, so two processes building the same field cannot tear the file.
func _cache_write(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var tmp := "%s.%d.tmp" % [path, OS.get_process_id()]
	var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return
	f.store_32(CACHE_MAGIC)
	for a: PackedFloat32Array in _cache_floats():
		f.store_buffer(a.to_byte_array())
	f.store_buffer(d_kind)
	f.store_buffer(d_dir)
	for t in TILES * TILES:
		f.store_buffer((tiles_h[t] as PackedInt32Array).to_byte_array())
		f.store_buffer(tiles_m[t] as PackedByteArray)
		f.store_buffer(tiles_r[t] as PackedByteArray)
	f.store_32(CACHE_MAGIC)
	f.close()
	var dir := DirAccess.open(CACHE_DIR)
	if dir == null:
		return
	if dir.rename(tmp.get_file(), path.get_file()) != OK:
		dir.remove(tmp.get_file())
	# Keep the newest few.
	var olds: Array = []
	for fname in dir.get_files():
		if fname.begins_with(CACHE_PREFIX) and fname.ends_with(".bin"):
			olds.append([FileAccess.get_modified_time(CACHE_DIR + "/" + fname), fname])
	olds.sort()
	for k in maxi(olds.size() - CACHE_KEEP, 0):
		dir.remove(String(olds[k][1]))


## Pads are levelled while the tiles are built (one pass). p: [Vector2 centre, radius, material or -1,
## height (m) or NAN for the design ground at the centre, Vector2 half extents or ZERO for a circle, apron (m)].
func _set_pads(list: Array) -> void:
	pads.clear()
	_tile_pads.clear()
	_tile_pads.resize(TILES * TILES)
	for t in TILES * TILES:
		_tile_pads[t] = []
	for p: Array in list:
		var c: Vector2 = p[0]
		var r := float(p[1])
		var hgt := NAN
		if p.size() > 3:
			hgt = float(p[3])
		if is_nan(hgt):
			hgt = roundf(landscape.sample_height(c.x, c.y) * 4.0) / 4.0
		var half := Vector2.ZERO
		if p.size() > 4:
			half = p[4]
		var apron := 3.0
		if p.size() > 5:
			apron = float(p[5])
		var rec := [c.x, c.y, r, hgt, int(p[2]), half.x, half.y, apron, p.size() > 6 and bool(p[6]), float(p[7]) if p.size() > 7 else 0.0]
		pads.append(rec)
		var reach := maxf(r, maxf(half.x, half.y) * 1.42) + apron + float(MARGIN) * CELL
		for tj in range(int(floor((c.y - reach - z0) / TILE_M)), int(floor((c.y + reach - z0) / TILE_M)) + 1):
			for ti in range(int(floor((c.x - reach - x0) / TILE_M)), int(floor((c.x + reach - x0) / TILE_M)) + 1):
				if ti >= 0 and tj >= 0 and ti < TILES and tj < TILES:
					(_tile_pads[tj * TILES + ti] as Array).append(rec)


## 0..1 inside the paved square (1 at the centre, 0 at the rim and beyond).
static func square_weight(x: float, z: float) -> float:
	var dx := (x - SQUARE_C.x) / SQUARE_R.x
	var dz := (z - SQUARE_C.y) / SQUARE_R.y
	return clampf(1.0 - (dx * dx + dz * dz), 0.0, 1.0)


# ------------------------------------------------------------------ queries (main thread or workers)

## Height units (0.25 m) of the cell at global cell coords; clamped at the basin edge.
func cell_h(ci: int, cj: int) -> int:
	if ci < 0 or cj < 0 or ci >= N or cj >= N:
		if not border.is_empty():
			var ak := _apron_key(ci, cj)
			if border.has(ak):
				return apron_h(ak, ci, cj)
		ci = clampi(ci, 0, N - 1)
		cj = clampi(cj, 0, N - 1)
	return (tiles_h[(cj >> 8) * TILES + (ci >> 8)] as PackedInt32Array)[(cj & 255) * TILE + (ci & 255)]


func cell_m(ci: int, cj: int) -> int:
	ci = clampi(ci, 0, N - 1)
	cj = clampi(cj, 0, N - 1)
	return (tiles_m[(cj >> 8) * TILES + (ci >> 8)] as PackedByteArray)[(cj & 255) * TILE + (ci & 255)]


## Top of the ground voxel at a world position (m).
func height_at(x: float, z: float) -> float:
	return float(cell_h(int(floor((x - x0) * INV_CELL)), int(floor((z - z0) * INV_CELL)))) * CELL


static func _apron_key(ci: int, cj: int) -> Vector2i:
	return Vector2i(-1 if ci < 0 else (1 if ci >= N else 0), -1 if cj < 0 else (1 if cj >= N else 0))


## Size in cells and first cell of an apron strip (a side's strip is APRON deep; a corner is APRON square).
static func apron_rect(ak: Vector2i) -> Rect2i:
	var o := Vector2i(-APRON if ak.x < 0 else (N if ak.x > 0 else 0), -APRON if ak.y < 0 else (N if ak.y > 0 else 0))
	return Rect2i(o, Vector2i(N if ak.x == 0 else APRON, N if ak.y == 0 else APRON))


func _apron_at(ak: Vector2i, ci: int, cj: int) -> int:
	var rc := apron_rect(ak)
	return clampi(cj - rc.position.y, 0, rc.size.y - 1) * rc.size.x + clampi(ci - rc.position.x, 0, rc.size.x - 1)


func apron_h(ak: Vector2i, ci: int, cj: int) -> int:
	return ((border[ak] as Array)[0] as PackedInt32Array)[_apron_at(ak, ci, cj)]


func apron_r(ak: Vector2i, ci: int, cj: int) -> int:
	return ((border[ak] as Array)[1] as PackedByteArray)[_apron_at(ak, ci, cj)]


## 1 when the cell is drawn as part of a road's smooth grade, 2 when it is natural ground that bends (bend_nodes), 3 when that is bare rock, else 0.
func cell_r(ci: int, cj: int) -> int:
	if ci < 0 or cj < 0 or ci >= N or cj >= N:
		if not border.is_empty():
			var ak := _apron_key(ci, cj)
			if border.has(ak):
				return apron_r(ak, ci, cj)
		ci = clampi(ci, 0, N - 1)
		cj = clampi(cj, 0, N - 1)
	return (tiles_r[(cj >> 8) * TILES + (ci >> 8)] as PackedByteArray)[(cj & 255) * TILE + (ci & 255)]


func mat_at(x: float, z: float) -> int:
	var ci := clampi(floori((x - x0) * INV_CELL), 0, N - 1)
	var cj := clampi(floori((z - z0) * INV_CELL), 0, N - 1)
	return (tiles_m[(cj >> 8) * TILES + (ci >> 8)] as PackedByteArray)[(cj & 255) * TILE + (ci & 255)] >> 2


## True when every cell under the rectangle (centre, half extents in m) has one height: a plateau a prop can sit on.
func is_flat(x: float, z: float, hx: float, hz: float) -> bool:
	var i0 := int(floor((x - hx - x0) * INV_CELL))
	var i1 := int(floor((x + hx - x0) * INV_CELL - 0.001))
	var j0 := int(floor((z - hz - z0) * INV_CELL))
	var j1 := int(floor((z + hz - z0) * INV_CELL - 0.001))
	var h := cell_h(i0, j0)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if cell_h(i, j) != h:
				return false
	return true


## Lowest and highest cell top (m) under a rectangle, as Vector2(min, max).
func height_range(x: float, z: float, hx: float, hz: float) -> Vector2:
	var i0 := int(floor((x - hx - x0) * INV_CELL))
	var i1 := int(floor((x + hx - x0) * INV_CELL - 0.001))
	var j0 := int(floor((z - hz - z0) * INV_CELL))
	var j1 := int(floor((z + hz - z0) * INV_CELL - 0.001))
	var lo := 1 << 30
	var hi := -(1 << 30)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var h := cell_h(i, j)
			lo = mini(lo, h)
			hi = maxi(hi, h)
	return Vector2(float(lo) * CELL, float(hi) * CELL)


func design(arr: PackedFloat32Array, x: float, z: float) -> float:
	var fx := clampf(x - dx0, 0.0, d_max)
	var fz := clampf(z - dz0, 0.0, d_max)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var r := iz * dg + ix
	return lerpf(lerpf(arr[r], arr[r + 1], tx), lerpf(arr[r + dg], arr[r + dg + 1], tx), tz)


func road_edge_at(x: float, z: float) -> float:
	var fx := clampf(x - dx0, 0.0, d_max)
	var fz := clampf(z - dz0, 0.0, d_max)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var r := iz * dg + ix
	var r0 := d_road[r]
	var r1 := d_road[r + dg]
	var lo := r0 + (d_road[r + 1] - r0) * tx
	var hi := r1 + (d_road[r + dg + 1] - r1) * tx
	return lo + (hi - lo) * tz


func river_edge_at(x: float, z: float) -> float:
	var fx := clampf(x - dx0, 0.0, d_max)
	var fz := clampf(z - dz0, 0.0, d_max)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - float(ix)
	var tz := fz - float(iz)
	var r := iz * dg + ix
	return lerpf(lerpf(d_river[r], d_river[r + 1], tx), lerpf(d_river[r + dg], d_river[r + dg + 1], tx), tz)


func slope_at(x: float, z: float) -> float:
	return design(d_slope, x, z)


## Natural ground does not stand in steps: turf, soil and sand off the pads, roads and paving bend. The bend is a surface on a
## lattice of BL cells (2 m), each node the mean of the natural cells within BW of it, bilinear between; where
## most of a lattice cell's ground lies within CRAG_TOLERANCE of it (_crag), all of it is drawn on it and walked on it. Cliffs and all that is built keep their steps.
## Bare rock bends as well, in planes: its nodes are thrown up and down by ROCK_ROUGH and every lattice cell has one light, so a stony hillside
## breaks like stone. It used to stand in terraces, an amphitheatre of benches; only a crag stands now.
const BENDS: Array[int] = [Mat.MEADOW, Mat.LUSH, Mat.DRY, Mat.FOREST, Mat.VERGE, Mat.SAND, Mat.SOIL, Mat.STUBBLE, Mat.MUD, Mat.MOSS, Mat.SCREE, Mat.GRAVEL]
const BL := 8
const BW := 6
const BN := N / BL + 5
const BC := N / BL + 2                   # lattice cells a side with one of margin: the crag flags that follow the nodes in `bends`
const BMIN := 6
const CRAG_TOLERANCE := 60.0             # units: only a sheer wall of 15 m keeps its faces (at 14 a bent hillside still wore a patch of stairs, and blocks stood by the bridge)
const CRAG_KIN := 4                      # a crag has so many crags among its eight neighbours: none stands alone on a slope
const ROCK_ROUGH := 1.6                  # units a node of bare rock is moved, up or down
var bends := PackedFloat32Array()        # (BN x BN) node heights in units, node (a, b) at [(b + 2) * BN + a + 2]; NAN: too little natural ground

var bent := PackedByteArray()            # (N x N) cell_bends of every cell, from the kernel; empty: asked cell by cell
var _has_bent := false


## The bend's cell flag for a material off pads and water: 2 it slopes, 3 bare rock, 0 it keeps its steps.
static func bend_flag(mat: int) -> int:
	return LIES_BENT_ROCK if mat == int(Mat.ROCK) else (LIES_BENT if BENDS.has(mat) else LIES_STEPPED)


## 0..1 by a node's place in the world (cells): the same on both sides of a page's border and in the kernel.
static func _node_hash(x: int, z: int) -> float:
	var h: int = (x * 374761393 + z * 668265263) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	h ^= h >> 16
	return float(h & 65535) / 65535.0


## What the kernel's static functions read of a field.
func kernel_dict() -> Dictionary:
	return {"tiles_h": tiles_h, "tiles_r": tiles_r, "tiles_m": tiles_m, "border": border, "x0": x0, "z0": z0, "bends": bends}


## Fills `bends`: once the cells and the borders stand.
func make_bends() -> void:
	if ClassDB.class_exists(&"RegionKernel") and ClassDB.class_has_method(&"RegionKernel", &"bend_nodes"):
		bends = ClassDB.class_call_static(&"RegionKernel", &"bend_nodes", kernel_dict())
		bent = ClassDB.class_call_static(&"RegionKernel", &"bent_cells", kernel_dict()) if ClassDB.class_has_method(&"RegionKernel", &"bent_cells") else PackedByteArray()
		_has_bent = not bent.is_empty()
		return
	bends = bend_nodes_gd()
	_has_bent = not bent.is_empty()


func bend_nodes_gd() -> PackedFloat32Array:
	var lo := -2 * BL - BW
	var rows := N + 4 * BL + 2 * BW
	var rs := PackedFloat32Array()
	var rn := PackedInt32Array()
	rs.resize(rows * BN)
	rn.resize(rows * BN)
	var ps := PackedFloat64Array()
	var pn := PackedInt32Array()
	var pk := PackedInt32Array()
	var rk := PackedInt32Array()
	pk.resize(rows + 1)
	rk.resize(rows * BN)
	var wx := int(round(x0 * INV_CELL))
	var wz := int(round(z0 * INV_CELL))
	ps.resize(rows + 1)
	pn.resize(rows + 1)
	for j in rows:
		for i in rows:
			var r := cell_r(lo + i, lo + j)
			var on := r != LIES_STEPPED      # a road's bed pulls the ground beside it to its own level
			ps[i + 1] = ps[i] + (float(cell_h(lo + i, lo + j)) if on else 0.0)
			pn[i + 1] = pn[i] + int(on)
			pk[i + 1] = pk[i] + (1 if r == LIES_BENT_ROCK else (-1000 if r == LIES_WAY else 0))     # no roughness by a road
		for a in BN:
			var c := (a - 2) * BL - lo
			rs[j * BN + a] = ps[c + BW] - ps[c - BW]
			rn[j * BN + a] = pn[c + BW] - pn[c - BW]
			rk[j * BN + a] = pk[c + BW] - pk[c - BW]
	var out := PackedFloat32Array()
	out.resize(BN * BN)
	for b in BN:
		var c2 := (b - 2) * BL - lo
		for a2 in BN:
			var s := 0.0
			var m := 0
			var rock := 0
			for k in range(c2 - BW, c2 + BW):
				s += rs[k * BN + a2]
				m += rn[k * BN + a2]
				rock += rk[k * BN + a2]
			if m < BMIN:
				out[b * BN + a2] = NAN
				continue
			var hgt := s / float(m)
			if rock > 0:
				hgt += (_node_hash(wx + (a2 - 2) * BL, wz + (b - 2) * BL) - 0.5) * 2.0 * ROCK_ROUGH * float(rock) / float(m)
			out[b * BN + a2] = hgt
	var nodes := out.duplicate()
	out.resize(BN * BN + 2 * BC * BC)
	var rw := BC + 2
	var raw := PackedInt32Array()
	raw.resize(rw * rw)
	for b3 in rw:
		for a3 in rw:
			raw[b3 * rw + a3] = _crag(nodes, a3 - 2, b3 - 2)
	for b4 in BC:
		for a4 in BC:
			var q := (b4 + 1) * rw + a4 + 1
			var near := 0
			for o: int in [-rw - 1, -rw, -rw + 1, -1, 1, rw - 1, rw, rw + 1]:
				near += int(raw[q + o] == 1)
			var stands := raw[q] == 2 or (raw[q] == 1 and near >= CRAG_KIN)
			out[BN * BN + b4 * BC + a4] = 1.0 if stands else 0.0
			out[BN * BN + BC * BC + b4 * BC + a4] = 1.0 if not stands and near >= 2 else 0.0      # at a crag's rim (hang_at)
	return out


## The bend's height (units) at a point in cells; NAN where one of its nodes has no ground to speak of.
const INV_BL := 1.0 / float(BL)
func bend_at(cx: float, cz: float) -> float:
	var sx := cx * INV_BL
	var sz := cz * INV_BL
	var a := floori(sx)
	var b := floori(sz)
	var fx := sx - float(a)
	var fz := sz - float(b)
	var k := (b + 2) * BN + a + 2
	var lo := bends[k] if fx == 0.0 else lerpf(bends[k], bends[k + 1], fx)
	if fz == 0.0:
		return lo
	return lerpf(lo, bends[k + BN] if fx == 0.0 else lerpf(bends[k + BN], bends[k + BN + 1], fx), fz)


## At a crag's rim the bend hangs down over the wall like a cloth cut in teeth, for its nodes are the mean of what lies above and
## below. Where it falls steeper than HANG there it is DRAWN as the crag itself, in blocks of half a metre that follow it; what one
## walks on stays the bend. The height (units) the mesh gives such a cell of the bend, or NO_HANG.
const HANG := 1.7
const NO_HANG := -(1 << 30)
func hang_at(ci: int, cj: int) -> int:
	if bends[BN * BN + BC * BC + (int(floor(float(cj) / float(BL))) + 1) * BC + int(floor(float(ci) / float(BL))) + 1] == 0.0:
		return NO_HANG
	var i := ci & ~1
	var j := cj & ~1
	var h00 := bend_at(i, j)
	var h10 := bend_at(i + 2, j)
	var h01 := bend_at(i, j + 2)
	var h11 := bend_at(i + 2, j + 2)
	var gx := (h10 + h11 - h00 - h01) * 0.25
	var gz := (h01 + h11 - h00 - h10) * 0.25
	return int(floor((h00 + h10 + h01 + h11) * 0.25 + 0.5)) if gx * gx + gz * gz > HANG * HANG else NO_HANG


## Whether cell (ci, cj) lies on the bend.
func cell_bends(ci: int, cj: int) -> bool:
	if not bent.is_empty() and ci >= 0 and cj >= 0 and ci < N and cj < N:
		return bent[cj * N + ci] != 0
	return cell_bends_gd(ci, cj)


func cell_bends_gd(ci: int, cj: int) -> bool:
	if bends.is_empty() or cell_r(ci, cj) < LIES_BENT:
		return false
	return bends[BN * BN + (int(floor(float(cj) / float(BL))) + 1) * BC + int(floor(float(ci) / float(BL))) + 1] == 0.0


## Whether lattice cell (a, b) is a crag and keeps its steps: most of its natural cells stand further off the bend than their
## tolerance. Whole lattice cells, not single ones: cell by cell a slope was left strewn with lone dark blocks. 1: it would be a
## crag, and is one among CRAG_KIN others (bend_nodes); 2: no ground to bend; 0: it bends.
func _crag(nodes: PackedFloat32Array, a: int, b: int) -> int:
	var k := (b + 2) * BN + a + 2
	var n00: float = nodes[k]
	var n10: float = nodes[k + 1]
	var n01: float = nodes[k + BN]
	var n11: float = nodes[k + BN + 1]
	if is_nan(n00 + n10 + n01 + n11):
		return 2
	var off := 0
	var all := 0
	for j in BL:
		var fz := (float(j) + 0.5) / float(BL)
		for i in BL:
			var r := cell_r(a * BL + i, b * BL + j)
			if r < LIES_BENT:
				continue
			var fx := (float(i) + 0.5) / float(BL)
			all += 1
			if absf(lerpf(lerpf(n00, n10, fx), lerpf(n01, n11, fx), fz) - float(cell_h(a * BL + i, b * BL + j))) > CRAG_TOLERANCE:
				off += 1
	return 1 if off * 2 > all else 0


## The drawn ground's height at a world position (m): the bend where the cell lies on it, else the cell's top. What stands or grows
## on natural ground stands here.
func surface_at(x: float, z: float) -> float:
	var u := (x - x0) * INV_CELL
	var w := (z - z0) * INV_CELL
	var ci := floori(u)
	var cj := floori(w)
	if ci >= 0 and cj >= 0 and ci < N and cj < N:
		if bent[cj * N + ci] != 0 if _has_bent else cell_bends_gd(ci, cj):
			var sx := u * INV_BL
			var sz := w * INV_BL
			var a := floori(sx)
			var b := floori(sz)
			var fx := sx - float(a)
			var fz := sz - float(b)
			var k := (b + 2) * BN + a + 2
			var b0 := bends[k]
			var b2 := bends[k + BN]
			var lo := b0 + (bends[k + 1] - b0) * fx
			var hi := b2 + (bends[k + BN + 1] - b2) * fx
			return (lo + (hi - lo) * fz) * CELL
		return float((tiles_h[(cj >> 8) * TILES + (ci >> 8)] as PackedInt32Array)[(cj & 255) * TILE + (ci & 255)]) * CELL
	return float(cell_h(ci, cj)) * CELL


## Lowest and highest DRAWN ground (m) under a rectangle (centre, half extents): height_range with the bend's own heights where cells lie
## on it. For a foot's breadth, not for fields of cells (each cell asks cell_bends).
func surface_range(x: float, z: float, hx: float, hz: float) -> Vector2:
	var u0 := (x - hx - x0) * INV_CELL
	var u1 := (x + hx - x0) * INV_CELL - 0.001
	var w0 := (z - hz - z0) * INV_CELL
	var w1 := (z + hz - z0) * INV_CELL - 0.001
	var lo := INF
	var hi := -INF
	for j in range(int(floor(w0)), int(floor(w1)) + 1):
		for i in range(int(floor(u0)), int(floor(u1)) + 1):
			if i >= 0 and j >= 0 and i < N and j < N and cell_bends(i, j):
				var a0 := maxf(u0, float(i))
				var a1 := minf(u1, float(i + 1))
				var b0 := maxf(w0, float(j))
				var b1 := minf(w1, float(j + 1))
				var h00 := bend_at(a0, b0)
				var h10 := bend_at(a1, b0)
				var h01 := bend_at(a0, b1)
				var h11 := bend_at(a1, b1)
				lo = minf(lo, minf(minf(h00, h10), minf(h01, h11)))
				hi = maxf(hi, maxf(maxf(h00, h10), maxf(h01, h11)))
			else:
				var h := float(cell_h(i, j))
				lo = minf(lo, h)
				hi = maxf(hi, h)
	return Vector2(lo * CELL, hi * CELL)


## Collision heights on a 0.5 m node grid (1025 x 1025): each node is the mean of the four cells that meet
## there, so a 0.25 m step becomes a short ramp a capsule walks up, and a 1 m cliff stays a wall.
func collision_heights() -> PackedFloat32Array:
	const NODES := 1025
	if ClassDB.class_exists(&"RegionKernel") and ClassDB.class_has_method(&"RegionKernel", &"bend_nodes"):
		return ClassDB.class_call_static(&"RegionKernel", &"node_heights", kernel_dict(), 0, 0, NODES, NODES, 1.0)
	var out := PackedFloat32Array()
	out.resize(NODES * NODES)
	var rows: Array = []
	rows.resize(NODES)
	var grp := WorkerThreadPool.add_group_task(func(nj: int) -> void:
		var row := PackedFloat32Array()
		row.resize(NODES)
		var cj1 := mini(nj * 2, N - 1)
		var cj0 := maxi(nj * 2 - 1, 0)
		var prev_t := -1
		var a0 := PackedInt32Array()
		var a1 := PackedInt32Array()
		for ni in NODES:
			var ci1 := mini(ni * 2, N - 1)
			var ci0 := maxi(ni * 2 - 1, 0)
			var sum := 0
			for ci: int in [ci0, ci1]:
				var tcol := ci >> 8
				if tcol != prev_t:
					prev_t = tcol
					a0 = tiles_h[(cj0 >> 8) * TILES + tcol]
					a1 = tiles_h[(cj1 >> 8) * TILES + tcol]
				sum += a0[(cj0 & 255) * TILE + (ci & 255)] + a1[(cj1 & 255) * TILE + (ci & 255)]
			row[ni] = float(sum) * (CELL * 0.25)
		if not bends.is_empty():
			for ni2 in range(0, NODES):
				var up := _bend_node(ni2, nj)
				if is_nan(up):
					up = _grade_node(ni2, nj)
				if not is_nan(up):
					row[ni2] = up
		rows[nj] = row,
		NODES, -1, true, "voxel terrain collision")
	_wait_group(grp)
	for nj in NODES:
		var row: PackedFloat32Array = rows[nj]
		var base := nj * NODES
		for ni in NODES:
			out[base + ni] = row[ni]
	# An open border's nodes average the cells on both sides, as the neighbour page's do, so the two floors meet.
	for ak: Vector2i in border:
		for k in NODES:
			var ni := (NODES - 1 if ak.x > 0 else 0) if ak.x != 0 else k
			var nj := (NODES - 1 if ak.y > 0 else 0) if ak.y != 0 else k
			out[nj * NODES + ni] = node_height(ni, nj)
	return out


## A road's smooth grade (m), as it is drawn (VoxelTerrainMesher._road_grade), at a node where four road cells meet: a step of the
## road's bed is a ramp to ride on as well as to look at (half a metre at the bridge's west end stopped every horse). NAN elsewhere.
func _grade_node(ni: int, nj: int) -> float:
	const R := 6                          # VoxelTerrainMesher.GRADE_R
	const TOLERANCE := 3.0                # VoxelTerrainMesher.GRADE_TOLERANCE
	var a := ni * 2
	var b := nj * 2
	for k in 4:
		if cell_r(a - 1 + (k & 1), b - 1 + (k >> 1)) != LIES_WAY:
			return NAN
	var s := 0
	var n := 0
	for j in range(b - R, b + R):
		for i in range(a - R, a + R):
			if cell_r(i, j) == LIES_WAY:
				s += cell_h(i, j)
				n += 1
	var at := float(s) / float(n)
	for k in 4:
		if absf(at - float(cell_h(a - 1 + (k & 1), b - 1 + (k >> 1)))) > TOLERANCE:
			return NAN
	return at * CELL


## Collision height (m) of a 0.5 m node: the mean of the four cells that meet there, across an open border too.
func node_height(ni: int, nj: int) -> float:
	var a := ni * 2
	var b := nj * 2
	var up := _bend_node(ni, nj)
	if is_nan(up):
		up = _grade_node(ni, nj)
	if not is_nan(up):
		return up
	return float(cell_h(a - 1, b - 1) + cell_h(a, b - 1) + cell_h(a - 1, b) + cell_h(a, b)) * (CELL * 0.25)


## The bend (m) at a 0.5 m node where all four cells that meet there lie on it, else NAN.
func _bend_node(ni: int, nj: int) -> float:
	if bends.is_empty():
		return NAN
	var a := ni * 2
	var b := nj * 2
	if cell_bends(a - 1, b - 1) and cell_bends(a, b - 1) and cell_bends(a - 1, b) and cell_bends(a, b):
		return bend_at(float(a), float(b)) * CELL
	return NAN


## Single-cell bumps in the whole basin (the ground_confetti "terrain bumps" definition). Must be 0.
func count_bumps() -> int:
	return _find_bumps().size()


## Cells standing above, or sunk below, all four neighbours: [Vector3i(ci, cj, replacement height)].
## `only`: tile ids to scan (empty = all).
func _find_bumps(only: Array = []) -> Array:
	var ids: Array = only
	if ids.is_empty():
		ids = range(TILES * TILES)
	var found: Array = []
	found.resize(ids.size())
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var t := int(ids[k])
		var ti := posmod(t, TILES)
		var tj := int(t / float(TILES))
		var arr: PackedInt32Array = tiles_h[t]
		var out: Array = []
		for j in TILE:
			var cj := tj * TILE + j
			if cj == 0 or cj == N - 1:
				continue
			var row := j * TILE
			var inner_j := j > 0 and j < TILE - 1
			for i in TILE:
				var h := arr[row + i]
				var a: int
				var b: int
				var d: int
				var e: int
				if inner_j and i > 0 and i < TILE - 1:
					a = arr[row + i - 1]
					b = arr[row + i + 1]
					if (h > a) != (h > b) or h == a or h == b:
						continue
					d = arr[row + i - TILE]
					e = arr[row + i + TILE]
				else:
					var ci := ti * TILE + i
					if ci == 0 or ci == N - 1:
						continue
					a = cell_h(ci - 1, cj)
					b = cell_h(ci + 1, cj)
					d = cell_h(ci, cj - 1)
					e = cell_h(ci, cj + 1)
				if h > a and h > b and h > d and h > e:
					out.append(Vector3i(ti * TILE + i, cj, maxi(maxi(a, b), maxi(d, e))))
				elif h < a and h < b and h < d and h < e:
					out.append(Vector3i(ti * TILE + i, cj, mini(mini(a, b), mini(d, e))))
		found[k] = out,
		ids.size(), -1, high_priority, "voxel terrain bumps")
	_wait_group(grp)
	var all: Array = []
	for k in ids.size():
		all.append_array(found[k] as Array)
	return all


## The tile passes leave a handful of single-cell bumps where two rules meet; level them (in a fixed order).
## After the first round only the tiles that changed, and their neighbours, are scanned again.
func _fix_bumps() -> void:
	var scan: Array = []
	for _round in 6:
		var list := _find_bumps(scan)
		if list.is_empty():
			return
		var touched := {}
		for b: Vector3i in list:
			var t := (b.y / TILE) * TILES + (b.x / TILE)
			var arr: PackedInt32Array = tiles_h[t]
			arr[(b.y % TILE) * TILE + (b.x % TILE)] = b.z
			tiles_h[t] = arr
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var ti := b.x / TILE + di
					var tj := b.y / TILE + dj
					if ti >= 0 and tj >= 0 and ti < TILES and tj < TILES:
						touched[tj * TILES + ti] = true
		scan = touched.keys()
		scan.sort()


func digest() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for t in TILES * TILES:
		ctx.update((tiles_h[t] as PackedInt32Array).to_byte_array())
		ctx.update(tiles_m[t] as PackedByteArray)
	return ctx.finish().hex_encode().substr(0, 16)


# ------------------------------------------------------------------ design grids

const ROAD_GRADE := 0.34               # a horse refuses 0.73 over her own length, and the ground's steps add to it


func _prepare_road_beds() -> void:
	var segs: Array = landscape._road_segments
	var n := segs.size()
	_seg_a.resize(n)
	_seg_b.resize(n)
	_seg_hw.resize(n)
	_seg_kind.resize(n)
	_seg_ha.resize(n)
	_seg_hb.resize(n)
	var si := 0
	for rid: String in landscape.road_splines:
		var poly: PackedVector2Array = landscape.road_splines[rid]
		var hs := PackedFloat32Array()
		hs.resize(poly.size())
		for k in poly.size():
			var p := poly[k]
			var redge := landscape._query_river_info(p.x, p.y).x
			# A road never runs under water: where it skirts the millpond it is a causeway.
			hs[k] = causeway_y if redge < 6.0 else maxf(landscape.sample_height(p.x, p.y), water_level + 0.7)
		for _pass in 3:
			var prev := hs.duplicate()
			for k in range(1, poly.size() - 1):
				hs[k] = prev[k - 1] * 0.25 + prev[k] * 0.5 + prev[k + 1] * 0.25
		# West of the stone bridge the ground falls to the river beside the road; the bed runs level with the deck's end over it, or a rider
		# goes down into a hole two metres deep and meets the deck half a metre up.
		if rid == "west_bridge_mill":
			var west := ValleyLandscapeBuilder.BRIDGE_CENTER.x - ValleyLandscapeBuilder.BRIDGE_HALF_LEN
			for k in poly.size():
				if poly[k].x < ValleyLandscapeBuilder.BRIDGE_CENTER.x:
					hs[k] = lerpf(hs[k], ValleyLandscapeBuilder.BRIDGE_END_Y, 1.0 - _sstep(9.0, 17.0, west - poly[k].x))
		# The switchback under the crag rose 0.47 m in a metre: a horse stopped on it. No steeper than a cart climbs; what is cut off
		# at its head is filled in at its foot.
		if rid == "south_watchtower_switchback":      # theme-lint: ok (road id)
			for _pass in 400:
				var most := 0.0
				for k in poly.size() - 1:
					var over := absf(hs[k + 1] - hs[k]) - ROAD_GRADE * poly[k].distance_to(poly[k + 1])
					if over > 0.002:
						most = maxf(most, over)
						var give := signf(hs[k + 1] - hs[k]) * over * 0.5
						hs[k] += give
						hs[k + 1] -= give
				if most == 0.0:
					break
		for k in poly.size() - 1:
			var seg: Dictionary = segs[si]
			_seg_a[si] = seg["a"]
			_seg_b[si] = seg["b"]
			_seg_hw[si] = float(seg["hw"])
			_seg_kind[si] = int(seg["kind"])
			_seg_ha[si] = hs[k]
			_seg_hb[si] = hs[k + 1]
			si += 1


func _build_design_grids() -> void:
	var rows: Array = []
	rows.resize(dg)
	var grp := WorkerThreadPool.add_group_task(_design_row_task.bind(rows), dg, -1, high_priority, "voxel terrain design")
	_wait_group(grp)
	d_h.resize(dg * dg)
	d_road.resize(dg * dg)
	d_bed.resize(dg * dg)
	d_kind.resize(dg * dg)
	d_river.resize(dg * dg)
	d_slope.resize(dg * dg)
	d_hw.resize(dg * dg)
	d_dir.resize(dg * dg)
	for j in dg:
		var r: Array = rows[j]
		var rh: PackedFloat32Array = r[0]
		var rr: PackedFloat32Array = r[1]
		var rb: PackedFloat32Array = r[2]
		var rk: PackedByteArray = r[3]
		var rv: PackedFloat32Array = r[4]
		var rw: PackedFloat32Array = r[5]
		var rd: PackedByteArray = r[6]
		var base := j * dg
		for i in dg:
			d_hw[base + i] = rw[i]
			d_dir[base + i] = rd[i]
			d_h[base + i] = rh[i]
			d_road[base + i] = rr[i]
			d_bed[base + i] = rb[i]
			d_kind[base + i] = rk[i]
			d_river[base + i] = rv[i]
	# Slope over a 4 m baseline, so the step class changes in broad zones, not cell by cell.
	for j in dg:
		var j0 := maxi(0, j - 2)
		var j1 := mini(dg - 1, j + 2)
		for i in dg:
			var i0 := maxi(0, i - 2)
			var i1 := mini(dg - 1, i + 2)
			var gx := (d_h[j * dg + i1] - d_h[j * dg + i0]) / float(i1 - i0)
			var gz := (d_h[j1 * dg + i] - d_h[j0 * dg + i]) / float(j1 - j0)
			d_slope[j * dg + i] = sqrt(gx * gx + gz * gz)


func _design_row_task(j: int, rows: Array) -> void:
	var rh := PackedFloat32Array()
	var rr := PackedFloat32Array()
	var rb := PackedFloat32Array()
	var rk := PackedByteArray()
	var rv := PackedFloat32Array()
	var rw := PackedFloat32Array()
	var rd := PackedByteArray()
	rw.resize(dg)
	rd.resize(dg)
	rh.resize(dg)
	rr.resize(dg)
	rb.resize(dg)
	rk.resize(dg)
	rv.resize(dg)
	var z := float(j) + dz0
	var buckets: Dictionary = landscape._road_buckets
	for i in range(design_i0, mini(design_i1, dg)):
		var x := float(i) + dx0
		rh[i] = landscape.sample_height(x, z)
		rv[i] = minf(landscape._query_river_info(x, z).x, 60.0)
		var best := 99.0
		var bed := 0.0
		var kind := 0
		var hw := 3.0
		var along_z := 0
		var key := landscape.road_bucket_key(x, z)
		if buckets.has(key):
			var p := Vector2(x, z)
			var list: PackedInt32Array = buckets[key]
			for si in list:
				var a := _seg_a[si]
				var ab := _seg_b[si] - a
				var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
				var edge := p.distance_to(a + ab * t) - _seg_hw[si]
				if edge < best:
					best = edge
					bed = lerpf(_seg_ha[si], _seg_hb[si], t)
					kind = _seg_kind[si]
					hw = _seg_hw[si]
					along_z = 1 if absf(ab.y) > absf(ab.x) else 0
		rr[i] = minf(best, 99.0)
		rb[i] = bed
		rk[i] = kind
		rw[i] = hw
		rd[i] = along_z
	rows[j] = [rh, rr, rb, rk, rv, rw, rd]


# ------------------------------------------------------------------ tiles

## The waterfall's rock bowl: the ledges, ribs and the wet cliff either side.
## The shore of the plunge pool, where the shore's skin leaves the ground bare (VoxelOverworld._mill_channel): the falls' ledges are not in it.
static func _pool_shore(x: float, z: float) -> bool:
	return absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 24.0 and z > ValleyLandscapeBuilder.FALLS_POOL_Z + 2.0 and z < -148.0


## The low bank round the plunge pool is stone to the turf's edge: a step of grass in it stood there on raw orange earth. Where it is a step
## over the water it is stone further in.
func _pool_bank(x: float, z: float, h: float, mb: int, river: float, s: int) -> int:
	if land_rev < SPRAY_REV or river > (5.5 if h < water_level + 0.95 else 1.0) + 3.0 * ValleyLandscapeBuilder._vnoise(x * 0.6 + 7.0, z * 0.6 - 3.0, s + 641):
		return mb
	var was := mb >> 2
	return Mat.ROCK * 4 + 2 if was == Mat.MEADOW or was == Mat.LUSH or was == Mat.DRY or was == Mat.FOREST or was == Mat.SOIL or was == Mat.SILT or was == Mat.MUD else mb


## The shelf before the falls: the cliff's own rock, black and shining where the spray falls, paler away from it, moss in the damp between.
## Every edge wanders: the pads that shape it are discs, and their stones lay in squares.
static func _shelf_material(x: float, z: float, h: float, mb: int, s: int) -> int:
	var was := mb >> 2
	if was != Mat.ROCK and was != Mat.WET and was != Mat.GRAVEL and was != Mat.SAND and was != Mat.SCREE:
		return mb
	var fine := (ValleyLandscapeBuilder._vnoise(x * 1.7 + 3.0, z * 1.7 - 8.0, s + 631) - 0.5) * 1.6 + (_h2(int(floor(x * 4.0)), int(floor(z * 4.0)), s + 633) - 0.5) * 0.5
	var slow := (ValleyLandscapeBuilder._vnoise(x * 0.45 - 5.0, z * 0.45 + 2.0, s + 635) - 0.5) * 5.0
	var away := z + 159.0 + slow + fine                # metres from the reach of the spray
	var damp := ValleyLandscapeBuilder._vnoise(x * 0.5 + 9.0, z * 0.5 + 4.0, s + 637) + fine * 0.09
	if damp > 0.75:
		return Mat.MOSS * 4 + 3
	if away < 0.0:
		return Mat.WET * 4 + (1 if away < -2.0 else 0)
	if away < 1.2 and fine > 0.0:
		return Mat.WET * 4
	return (Mat.SCREE * 4 + 3) if ValleyLandscapeBuilder._vnoise(h * 5.0 + x * 0.3, z * 0.7, s + 639) + fine * 0.12 > 0.62 else (Mat.ROCK * 4 + 2)


## Where earth has gathered on that shelf turf grows, in tongues and islands with bare stone between them: none in the heaviest spray and
## none on the water's very edge.
static func _shelf_turf(x: float, z: float, over: float, s: int) -> bool:          # `over` = metres over the pool
	var n := ValleyLandscapeBuilder._vnoise(x * 0.38 + 6.0, z * 0.38 - 4.0, s + 651) * 0.6 + ValleyLandscapeBuilder._vnoise(x * 1.5 - 2.0, z * 1.5 + 9.0, s + 653) * 0.4
	return n > 0.42 + 0.35 * (1.0 - _sstep(0.3, 0.75, over)) + 0.30 * (1.0 - _sstep(-162.0, -158.5, z)) * (1.0 - _beside_spray(x, z, s))


## 0 before the falls' sheet, 1 so far to its side that its spray does not reach there.
static func _beside_spray(x: float, z: float, s: int) -> float:
	return _sstep(3.0, 7.5, absf(x + 84.75) - 7.25 + (ValleyLandscapeBuilder._vnoise(x * 0.7 + 1.0, z * 0.7 - 6.0, s + 657) - 0.5) * 4.0)


## The turf of the hill beside the falls.
func _hill_turf(x: float, z: float, s: int) -> int:
	return Mat.FOREST if _forest_floor(x, z) > 0.3 + ValleyLandscapeBuilder._vnoise(x * 0.07 - 3.0, z * 0.07 + 8.0, s + 517) * 0.45 else Mat.DRY


## Whether plants may stand here though the falls' pads and the way up to them keep trees off.
func shelf_grows(x: float, z: float) -> bool:
	return green_shelf and grown_cliff and land_rev >= SPRAY_REV and _pool_shore(x, z)


static func _in_falls(x: float, z: float) -> bool:
	return absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) < 24.0 and z > -181.0 and z < -160.0


static func _h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


static func _sstep(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _tile_task(t: int) -> void:
	var c := cells_of(posmod(t, TILES) * TILE, int(t / float(TILES)) * TILE, TILE, TILE, _tile_pads[t] if not _tile_pads.is_empty() else [])
	tiles_h[t] = c[0]
	tiles_m[t] = c[1]
	tiles_r[t] = c[2]


## The cells of a rectangle (first cell ci0, cj0 of this page; nw x nh cells): [heights, materials, road flags]. It is
## a pure function of the design round it, so a neighbour page's border can be computed without that page.
func cells_of(ci0: int, cj0: int, nw: int, nh: int, my_pads: Array) -> Array:
	var w := nw + MARGIN * 2
	var wh := nh + MARGIN * 2
	var hq := PackedInt32Array()
	hq.resize(w * wh)
	var mm := PackedByteArray()
	mm.resize(nw * nh)
	var rr := PackedByteArray()
	rr.resize(nw * nh)
	var s := seed_val
	var slopes := land_rev >= SLOPES_REV
	var blocks := PackedByteArray()          # (ground 4) cells of the falls' rock and stones, margin and all
	blocks.resize(w * wh)
	for lj in wh:
		var cj := cj0 + lj - MARGIN
		var z := (float(cj) + 0.5) * CELL + z0
		var fz := clampf(z - dz0, 0.0, d_max)
		var iz := int(fz)
		var tz := fz - float(iz)
		var inner_j := lj >= MARGIN and lj < MARGIN + nh
		for li in w:
			var ci := ci0 + li - MARGIN
			var x := (float(ci) + 0.5) * CELL + x0
			var fx := clampf(x - dx0, 0.0, d_max)
			var ix := int(fx)
			var tx := fx - float(ix)
			var r := iz * dg + ix
			var h := lerpf(lerpf(d_h[r], d_h[r + 1], tx), lerpf(d_h[r + dg], d_h[r + dg + 1], tx), tz)
			var road := lerpf(lerpf(d_road[r], d_road[r + 1], tx), lerpf(d_road[r + dg], d_road[r + dg + 1], tx), tz)
			var river := lerpf(lerpf(d_river[r], d_river[r + 1], tx), lerpf(d_river[r + dg], d_river[r + dg + 1], tx), tz)
			var slope := lerpf(lerpf(d_slope[r], d_slope[r + 1], tx), lerpf(d_slope[r + dg], d_slope[r + dg + 1], tx), tz)
			var unit := 1
			var on_road := false
			if road < 6.0 and river > 2.0:
				var bed := lerpf(lerpf(d_bed[r], d_bed[r + 1], tx), lerpf(d_bed[r + dg], d_bed[r + dg + 1], tx), tz)
				h = lerpf(bed, h, _sstep(0.9, 6.0, road))
				on_road = road < 0.9
			if not on_road:
				if h < water_level - 0.2:
					unit = 2
				elif slope > 1.0:
					unit = 6
				elif slope > 0.42:
					unit = 4
				elif slope > 0.11:
					unit = 2
				if slopes and road < 1.5 and river > 2.0:
					unit = 1                                  # its shoulder is drawn on the road's grade: a step of one and a half metres stood out of it as a block
				if river < 1.0 and _in_falls(x, z):
					unit = 1                                  # the falls' ledges and ribs keep their exact heights
			var pad_mat := -1
			var padded := false
			var on_pad := false              # on a laid pad itself (floor, yard, rock), not in its apron; one of turf or bare earth bends like the land round it
			var worn := false
			var bank := false                # on a laid bank: it bends down to the shore's skin
			var behind := false              # the wall a bank leans on: it does not pull the bend up
			for pd: Array in my_pads:
				if float(pd[9]) > 0.0:
					# A bank: from the pad's height it falls evenly by pd[9] a metre up the river and a third more across it, on this side (smaller z) of its middle, and
					# comes out of the land west of it over two metres. Never under what lies low at the shore.
					var bdx := x - float(pd[0])
					var bdz := float(pd[1]) - z
					var bw := _sstep(-1.0, 1.3, bdx)
					if bdz < 0.0 or bw <= 0.0 or on_road:
						behind = behind or (bw > 0.0 and bdz < 0.0 and bdz > -1.75)
						continue
					var bh := float(pd[3]) - float(pd[9]) * maxf(0.0, sqrt(1.82 * maxf(bdx, 0.0) * maxf(bdx, 0.0) + bdz * bdz) - float(pd[2]))
					if bh <= water_level + 0.1 and h <= water_level + 0.6:      # it raises nothing there: the shore keeps its own steps (a finer one stood under water as a chip of sand)
						continue
					h = lerpf(h, maxf(bh, minf(h, water_level + 0.6)), bw)
					unit = 1
					bank = bank or (bw > 0.5 and bh > water_level + 0.1)
					padded = padded or bank          # the road's shoulder in it is the bank's too
					continue
				# Distance on a 0.5 m lattice, so a pad's rim is square-stepped like everything else.
				var pdx := (floorf(x * 2.0) + 0.5) * 0.5 - float(pd[0])
				var pdz := (floorf(z * 2.0) + 0.5) * 0.5 - float(pd[1])
				var dd := 0.0
				var pr := float(pd[2])
				if float(pd[5]) > 0.0:
					# Rectangle: distance outside the box (0 inside); the apron starts at its edge.
					var ox := maxf(absf(pdx) - float(pd[5]), 0.0)
					var oz := maxf(absf(pdz) - float(pd[6]), 0.0)
					dd = sqrt(ox * ox + oz * oz)
					pr = 0.0
				else:
					dd = sqrt(pdx * pdx + pdz * pdz)
				var ap := float(pd[7])
				# Roads keep their own bed, except where they cross the square: its floor is laid over them (a road
				# bed left a 0.25 m hump across the setts at the crossroads).
				var square_pad := float(pd[5]) == SQUARE_R.x and float(pd[6]) == SQUARE_R.y
				if dd < pr + ap and (not on_road or square_pad):
					padded = true
					h = lerpf(float(pd[3]), h, _sstep(pr, pr + ap, dd))
					if dd <= pr:
						var laid := int(pd[4])
						on_pad = on_pad or not (laid < 0 or laid == Mat.LUSH or laid == Mat.DIRT or bool(pd[8]))      # (pd[8]: a trodden path, stones and mud too)
						unit = 1
						if (dd <= pr - 0.5 or pr == 0.0) and not (worn and int(pd[4]) < 0):
							pad_mat = int(pd[4])
				if not slopes:
					if bool(pd[8]) and dd <= pr - 0.5:
						worn = true
						pad_mat = int(pd[4])
				elif bool(pd[8]) and float(pd[5]) > 0.0 and dd <= 0.0:
					worn = true                               # a trodden path laid as a rectangle, whole to its edge: under the bridge the road's own dirt lay on it
					bank = true                               # and it bends up to a bank it leads to
					pad_mat = int(pd[4])
				elif bool(pd[8]) and dd < pr + 1.0 and Vector2(x - float(pd[0]), z - float(pd[1])).length() <= pr - 0.55 + 0.75 * (ValleyLandscapeBuilder._vnoise(x * 1.7, z * 1.7, s + 623) - 0.35):
					worn = true                               # a path trodden through the road's grass verge: its ground, at the road's own height
					pad_mat = int(pd[4])
			var rock := Vector2i(-1, -1)      # a block of the falls' cliff: its height in units, its material and shade
			var by_cliff := land_rev >= SPRAY_REV and not on_road and not padded and absf(x - CLIFF_C.x) < CLIFF_HALF.x and absf(z - CLIFF_C.y) < CLIFF_HALF.y
			var stone := stone_at(x, z) if land_rev >= SPRAY_REV and not on_road and not grown_cliff else -1000
			if stone > -1000:
				rock = Vector2i(stone, Mat.WET * 4 + (1 if _h2(int(x * 2.0), int(z * 2.0), 113) > 0.3 else 2))
			elif by_cliff and grown_cliff:
				unit = 1                                  # the hill's own slope: the rock that stands in it is a body (FallsRock)
			elif by_cliff:
				rock = _cliff_cell(x, z, h, river, s)
				if rock.y < 0 and river > 1.0:
					unit = mini(unit, 2)
			# The stream above the falls and its banks lie in one slope, bed and turf: they stood in steps of clay along the foot of both hills.
			var by_stream := land_rev >= SPRAY_REV and rock.y < 0 and not on_road and not padded and river < 14.0 and absf(x - RIFFLE_C.x) < RIFFLE_HALF.x and absf(z - RIFFLE_C.y) < RIFFLE_HALF.y
			var rough := unit                 # how steep the ground is, to the materials
			if by_stream:
				unit = 1
			if by_stream and river < 0.5:
				# The bed comes down to the lip in tongues, not in bars across the stream.
				h = design(d_h, x, z + riffle(x, z) + (ValleyLandscapeBuilder._vnoise(x * 1.3, z * 0.7, 6317) - 0.5) * 2.4)
			if by_cliff and grown_cliff and x > -77.4 and x < -68.0 and z > -184.0 and z < -175.0 and h < 11.25:
				# The stream's right bank down to the lip: the ground lay a hand under the water there, which ran out over the cliff's head and
				# ended in a ruled edge.
				var edge := -76.9 + (ValleyLandscapeBuilder._vnoise(z * 0.8, 3.0, 6318) - 0.5) * 1.1
				var up := smoothstep(edge - 0.5, edge + 0.7, x) * smoothstep(-184.0, -181.5, z) * (1.0 - smoothstep(-176.4, -175.0, z))
				h = lerpf(h, 11.25, up)
			var q := int(round(h * INV_CELL / float(unit))) * unit if rock.y < 0 else rock.x
			hq[lj * w + li] = q
			if rock.y >= 0:
				blocks[lj * w + li] = 1
			if inner_j and li >= MARGIN and li < MARGIN + nw:
				var nr := r + (dg if tz > 0.5 else 0) + (1 if tx > 0.5 else 0)
				var mb := _material(ci, cj, x, z, h, road, river, slope, rough, s, d_kind[nr], d_hw[nr], d_dir[nr]) if slopes else _material_stepped(ci, cj, x, z, h, road, river, slope, unit, s, d_kind[nr], d_hw[nr], d_dir[nr])
				if pad_mat >= 0 and (road > 0.4 or worn):
					var paved := pad_mat == Mat.COBBLE or pad_mat == Mat.COBBLE_Z or pad_mat == Mat.FLAG or pad_mat == Mat.KERB
					if not ((mb >> 2) == Mat.COBBLE or (mb >> 2) == Mat.COBBLE_Z or (mb >> 2) == Mat.FLAG or (mb >> 2) == Mat.KERB):
						mb = pad_mat * 4 + (0 if paved else (mb & 3))
				if bank and ((mb >> 2) == Mat.SAND or (mb >> 2) == Mat.GRAVEL):
					mb = Mat.MUD * 4 + (mb & 3)      # one ground from the path to the turf, not a patchwork
				if slopes and _pool_shore(x, z) and h > water_level + (-0.6 if grown_cliff and land_rev >= SPRAY_REV else 0.1) and h < water_level + 1.5:
					mb = _shelf_material(x, z, h, _pool_bank(x, z, h, mb, river, s), s)
				if grown_cliff and land_rev >= SPRAY_REV and _pool_shore(x, z) and (mb >> 2) in [Mat.MOSS, Mat.SCREE]:
					mb = Mat.ROCK * 4 + 2                 # one shelf of stone: what is moss on it and what is wet the shader draws (falls_at), these lay there in squares
				if (mb >> 2) in LOOSE and h > water_level - 1.1 and shelf_grows(x, z):
					mb = Mat.ROCK * 4 + 2                 # the shelf's stone goes on under the water's edge: gravel and silt stood out of it there in pale splinters
				if (mb >> 2) == Mat.WET and h > water_level + 0.2 and shelf_grows(x, z) and _beside_spray(x, z, s) > 0.5:
					mb = Mat.ROCK * 4 + 2                 # no spray comes so far to the side: the stone there was black and bare
				if green_shelf and grown_cliff and land_rev >= SPRAY_REV and _pool_shore(x, z) and (mb >> 2) == Mat.ROCK and h > water_level + 0.3 and _shelf_turf(x, z, h - water_level, s):
					# Deep grass in the damp, where moss runs on between it (voxel_terrain.gdshader); further out the hill's own turf comes in.
					var away := Vector2(maxf(absf(x - ValleyLandscapeBuilder.WATERFALL_CENTER.x) - 8.0, 0.0), z + 165.5).length() + (ValleyLandscapeBuilder._vnoise(x * 0.9 - 4.0, z * 0.9 + 1.0, s + 655) - 0.5) * 4.0
					mb = (Mat.LUSH if away < 10.0 else _hill_turf(x, z, s)) * 4 + (mb & 3)
				if by_cliff and grown_cliff and x > -95.0 and x < -74.5 and z > ValleyLandscapeBuilder.FALLS_LIP_Z + 1.0 and z < ValleyLandscapeBuilder.FALLS_POOL_Z + 1.5 and (mb >> 2) != Mat.WET:
					mb = Mat.ROCK * 4 + 2                 # one stone down to the pool's bed: a square of silt and moss stood in the wall. (WET is the same stone to the eye: voxel_terrain.gdshader, falls_rock)
				elif by_cliff and grown_cliff and rock_foot and (mb >> 2) in LOOSE and z > ValleyLandscapeBuilder.FALLS_LIP_Z + 1.0 and z < ValleyLandscapeBuilder.FALLS_POOL_Z + 1.2 + 2.0 * ValleyLandscapeBuilder._vnoise(x * 0.5 + 2.0, z * 0.5, 6321):
					mb = Mat.ROCK * 4 + 2                 # ... and beside the sheet to both sides: the pool's gravel and silt went up the cliff's foot there, pale, with a saw's edge
				if by_cliff and grown_cliff and h > water_level + 0.4 and (river > 0.6 or _beside_sheet(x, z)) and slope > _turf_holds(x, z, river, s):
					mb = Mat.ROCK * 4 + 2                 # too steep for turf
				elif by_cliff and grown_cliff and river > 1.0 and h > water_level + 1.5 and (mb >> 2) in [Mat.ROCK, Mat.SCREE, Mat.SAND, Mat.SOIL, Mat.GRAVEL, Mat.WET, Mat.LUSH, Mat.MOSS]:
					# Turf, and the same as on the hill beside it (_material): bare wet ground lay there as a black patch with a saw's edge.
					mb = _hill_turf(x, z, s) * 4 + (mb & 3)
				elif by_cliff and rock.y < 0 and river > 2.5 and h > water_level + 1.5 and (mb >> 2) in [Mat.ROCK, Mat.SCREE, Mat.SAND, Mat.SOIL, Mat.GRAVEL]:
					mb = (Mat.FOREST if _forest_floor(x, z) > 0.5 else Mat.LUSH) * 4 + (mb & 3)      # turf runs up to the blocks: no bare strip between them
				if not _retold.is_empty() and _retold.has(mb >> 2):
					mb = int(_retold[mb >> 2]) * 4 + (mb & 3)
				if rock.y >= 0:
					mm[(lj - MARGIN) * nw + (li - MARGIN)] = rock.y      # a block keeps its steps
					continue
				mm[(lj - MARGIN) * nw + (li - MARGIN)] = mb
				if not slopes:
					if road < 1.5 and river > 2.0 and not padded and square_weight(x, z) <= 0.0:
						rr[(lj - MARGIN) * nw + (li - MARGIN)] = 1
					continue
				if grown_cliff and not on_road and (not padded or (soft_pads and not on_pad and shelf_grows(x, z))) and land_rev >= SPRAY_REV and (by_cliff or _pool_shore(x, z)):      # (under the sheet too: its steps stood beside the water as a pillar of blocks)
					rr[(lj - MARGIN) * nw + (li - MARGIN)] = LIES_BENT
					continue
				if by_stream and z < -181.0:
					rr[(lj - MARGIN) * nw + (li - MARGIN)] = maxi(bend_flag(mb >> 2), LIES_BENT)
					continue
				if behind:
					continue
				# Road bed and shoulder, off the square and off levelled pads: drawn as a smooth grade. By the river all that stands over the
				# shore's skin bends too: two metres of it stood there in blocks.
				if (river > 2.0 or (river > 0.6 and h > water_level + 1.4 and not _in_falls(x, z))) and not on_pad and square_weight(x, z) <= 0.0:
					if road >= 1.5 or padded:
						rr[(lj - MARGIN) * nw + (li - MARGIN)] = bend_flag(mb >> 2)
					elif river > 2.0 or not _under_deck(x, z):      # (the bank under the bridge's deck is no road: a metre's step stood in its bed)
						rr[(lj - MARGIN) * nw + (li - MARGIN)] = LIES_WAY
				elif bank and h > water_level + 0.2:
					rr[(lj - MARGIN) * nw + (li - MARGIN)] = bend_flag(mb >> 2)
				elif _pool_shore(x, z) and h > water_level + 0.1:
					rr[(lj - MARGIN) * nw + (li - MARGIN)] = LIES_BENT      # the rock shelf before the falls and the pool's banks: worn by the water, in no steps
	# Beside a stone that stands the stream's ground keeps its own height: a bent cell draws the wall up to its neighbour in its own stuff,
	# and the rocks in the water wore skirts of clay.
	if land_rev >= SPRAY_REV and blocks.has(1):
		for j in nh:
			for i in nw:
				if rr[j * nw + i] < LIES_BENT or z0 + (float(cj0 + j) + 0.5) * CELL > -181.0:
					continue
				var k := (j + MARGIN) * w + i + MARGIN
				if blocks[k - 1] + blocks[k + 1] + blocks[k - w] + blocks[k + w] > 0 and design(d_river, x0 + (float(ci0 + i) + 0.5) * CELL, z0 + (float(cj0 + j) + 0.5) * CELL) < 2.5:
					rr[j * nw + i] = LIES_STEPPED
	# Neighbour passes (Jacobi, so the result does not depend on which tile computes a cell).
	for _pass in MARGIN - 1:
		var src := hq.duplicate()
		for lj in range(1, wh - 1):
			var row := lj * w
			for li in range(1, w - 1):
				var c := src[row + li]
				var a := src[row + li - 1]
				var b := src[row + li + 1]
				var d := src[row + li - w]
				var e := src[row + li + w]
				if c > a and c > b:
					var m1 := maxi(a, b)
					if c > d and c > e:
						c = maxi(m1, maxi(d, e))
					else:
						c = m1
				elif c > d and c > e:
					c = maxi(d, e)
				elif c < a and c < b:
					var m2 := mini(a, b)
					if c < d and c < e:
						c = mini(m2, mini(d, e))
					else:
						c = m2
				elif c < d and c < e:
					c = mini(d, e)
				hq[row + li] = c
	var out := PackedInt32Array()
	out.resize(nw * nh)
	for j in nh:
		var srow := (j + MARGIN) * w + MARGIN
		var drow := j * nw
		for i in nw:
			out[drow + i] = hq[srow + i]
	return [out, mm, rr]


## (ground 4) Whether the falls' sheet leaves this place of the river's breadth bare: the rock on both sides of it, the bed above its lip and
## the pool's. Under the sheet the ledges keep their steps, as the water is laid over them.
static func _beside_sheet(x: float, z: float) -> bool:
	return x > -78.1 or x < -91.4 or z < ValleyLandscapeBuilder.FALLS_LIP_Z - 1.0 or z > ValleyLandscapeBuilder.FALLS_POOL_Z + 1.0


## (ground 4) How steep turf still holds on the falls' cliff: less by the water, more toward the slopes beside it, and unevenly everywhere,
## so that the rock comes out of the grass in tongues and ends before its own rectangle does.
static func _turf_holds(x: float, z: float, river: float, s: int) -> float:
	var out := maxf(absf(x - CLIFF_C.x) / CLIFF_HALF.x, absf(z - CLIFF_C.y) / CLIFF_HALF.y)
	var uneven := ValleyLandscapeBuilder._vnoise(x * 0.16 + 3.0, z * 0.16 - 8.0, s + 661) * 0.65 + ValleyLandscapeBuilder._vnoise(x * 0.62 - 4.0, z * 0.62 + 2.0, s + 673) * 0.35 - 0.5
	return 0.80 + uneven * 1.5 * _sstep(1.0, 5.0, river) + 4.0 * _sstep(0.45, 1.0, out + uneven * 0.55) + 9.0 * _sstep(0.93, 1.0, out)


## The cliff the falls come over (ground 4): blocks a stride and more wide in beds of uneven thickness, broad enough to read as rock from
## the pool. Rounded cell by cell its face was a comb of ribs a hand wide wherever it does not run along the axes. Toward the slopes beside
## it the blocks stand singly, as shoulders out of the turf and rubble at the foot, some with turf on them.
static var grown_cliff := true           # false: the cliff in blocks, as it was before it had a body of rock (tests)
static var green_shelf := true           # false: the shelf before the pool is all rock, a smooth green skin without a blade on it (tests)
static var soft_pads := true             # false: where a pad runs out into the pool its bank lies in steps, their sides raw earth (tests)
static var rock_foot := true             # false: the pool's gravel and silt lie on the cliff's foot (tests)
const LOOSE: Array[int] = [Mat.GRAVEL, Mat.SAND, Mat.SILT, Mat.SOIL, Mat.MUD, Mat.SCREE]
const CLIFF_C := Vector2(-82.0, -173.0)
const CLIFF_HALF := Vector2(34.0, 14.0)
const RIFFLE_C := Vector2(-84.0, -215.0)      # the stream above the falls, from near the border to the lip's water
const RIFFLE_HALF := Vector2(60.0, 35.0)
const CLIFF_BEDS: Array[int] = [6, 4, 7, 5, 3, 8]      # units; the beds run true across the whole face
## Stones that stand in the stream on the lip: [x, z, half x, half z, top (m)].
const LIP_STONES: Array = [[-89.4, -175.6, 0.45, 0.6, 11.5], [-85.9, -175.1, 0.8, 0.55, 11.25], [-85.2, -175.7, 0.4, 0.4, 11.75], [-79.7, -175.4, 0.55, 0.5, 11.5],
	# Two heaps in the stream above, low and broad.
	[-86.4, -183.2, 0.7, 0.55, 11.5], [-85.6, -183.6, 0.5, 0.4, 11.25], [-86.6, -182.5, 0.45, 0.35, 11.25],
	[-79.0, -182.2, 0.75, 0.5, 11.25], [-78.3, -181.8, 0.55, 0.6, 11.5], [-79.5, -181.7, 0.35, 0.35, 11.25],
	# Rubble at the foot of the wall right of the falls.
	[-75.6, -165.2, 0.9, 0.7, -0.25], [-74.6, -164.7, 0.5, 0.5, -1.0], [-73.2, -165.4, 0.7, 0.9, 0.5], [-72.6, -164.6, 0.8, 0.5, -0.75], [-71.6, -165.2, 0.6, 0.6, 0.0],
	# Stones along the edge of the bank before it.
	[-78.2, -154.1, 0.6, 0.5, -0.75], [-76.5, -153.1, 0.55, 0.5, -0.5], [-75.6, -152.6, 0.8, 0.6, -1.0], [-73.0, -152.8, 0.9, 0.6, -0.75], [-72.0, -152.4, 0.5, 0.5, -1.25],
	[-69.7, -152.5, 0.6, 0.6, -0.5], [-70.6, -152.2, 0.4, 0.4, -1.25]]


## How far (m) down the stream the step that belongs here lies, tongue by tongue: for its bed and for its water (RegionDesign.bel_reach_level).
static func riffle(x: float, z: float) -> float:
	return (ValleyLandscapeBuilder._vnoise(x * 0.55 + 2.0, z * 0.13 - 6.0, 6313) - 0.5) * 5.5 * _sstep(0.0, 4.0, RIFFLE_HALF.y - absf(z - RIFFLE_C.y))


## The middle of the uneven block that holds (x, z).
static func cliff_block(x: float, z: float) -> Vector2:
	var lane := int(floor(x / 3.5))
	var k := int(floor(z / 1.75))
	var z0k := float(k) * 1.75 + floorf(_h2(k, lane, 71) * 6.0) * 0.25 - 0.25
	var z1k := float(k + 1) * 1.75 + floorf(_h2(k + 1, lane, 71) * 6.0) * 0.25 - 0.25
	if z < z0k:
		k -= 1
		z1k = z0k
		z0k = float(k) * 1.75 + floorf(_h2(k, lane, 71) * 6.0) * 0.25 - 0.25
	elif z >= z1k:
		k += 1
		z0k = z1k
		z1k = float(k + 1) * 1.75 + floorf(_h2(k + 1, lane, 71) * 6.0) * 0.25 - 0.25
	var off := floorf(_h2(k, 5, 73) * 8.0) * 0.25
	var i := int(floor((x - off) / 2.0))
	var x0i := off + float(i) * 2.0 + floorf(_h2(i, k, 79) * 5.0) * 0.25 - 0.5
	var x1i := off + float(i + 1) * 2.0 + floorf(_h2(i + 1, k, 79) * 5.0) * 0.25 - 0.5
	if x < x0i:
		i -= 1
		x1i = x0i
		x0i = off + float(i) * 2.0 + floorf(_h2(i, k, 79) * 5.0) * 0.25 - 0.5
	elif x >= x1i:
		i += 1
		x0i = x1i
		x1i = off + float(i + 1) * 2.0 + floorf(_h2(i + 1, k, 79) * 5.0) * 0.25 - 0.5
	return Vector2((x0i + x1i) * 0.5, (z0k + z1k) * 0.5)


## The top of the bed that height u (units) lies in.
static func cliff_bed(u: float) -> int:
	var all := 33
	var n := int(floor(u / float(all)))
	var left := u - float(n * all)
	var top := n * all
	for b: int in CLIFF_BEDS:
		if left < float(b) * 0.6:
			return top
		left -= float(b)
		top += b
	return top


## The height (units) of the stone of LIP_STONES that covers (x, z), or -1000. `round_it`: so far (m) beside one counts too.
static func stone_at(x: float, z: float, round_it := 0.0) -> int:
	if absf(x - CLIFF_C.x) > 16.0 or z < -188.0 or z > -150.0:
		return -1000
	for st: Array in LIP_STONES:
		if absf(x - float(st[0])) < float(st[2]) + round_it and absf(z - float(st[1])) < float(st[3]) + round_it:
			return roundi(float(st[4]) * INV_CELL)
	return -1000


func _cliff_cell(x: float, z: float, h: float, river: float, s: int) -> Vector2i:
	# The stream's bed keeps its heights: under the falling sheet, and above it as far as the water covers it.
	if river < 0.5 and ((z > -178.4 and z < -165.5 and x > -91.0 and x < -78.5) or (z < -175.6 and h < 10.95)):
		return Vector2i(-1, -1)
	var c := cliff_block(x, z)
	var i := int(floor(c.x * 4.0))
	var j := int(floor(c.y * 4.0))
	var hc := design(d_h, c.x, c.y)
	# The face of the falls beside the sheet, ledges and all, is blocks to the last corner; one that reaches out over the pool stands
	# as a low step at its foot.
	var slope_here := design(d_slope, x, z) if river >= 0.5 else 1.0
	var face := z > ValleyLandscapeBuilder.FALLS_LIP_Z + 0.6 and river < 4.5 and slope_here > 0.6 and h > water_level + 0.4
	if hc < water_level + 0.4:
		if (not face and slope_here < 1.0) or h < water_level + 0.4:
			return Vector2i(-1, -1)
		face = true
		hc = water_level + 0.9 + 2.2 * _h2(i, j, 91)
	var rc := design(d_river, c.x, c.y)
	var sc := design(d_slope, c.x, c.y)
	# How far out of the cliff's middle, its edge wandering: no arch and no straight seam.
	var out := maxf(absf(c.x - CLIFF_C.x) / CLIFF_HALF.x, absf(c.y - CLIFF_C.y) / CLIFF_HALF.y)
	# (A sheer face is blocks as far as it goes: left to the slope's own steps it stood in ribs.)
	var whole := _sstep(0.45, 1.0, sc) * (1.0 - (1.0 - _sstep(1.1, 1.6, sc)) * _sstep(0.62, 0.98, out + (ValleyLandscapeBuilder._vnoise(c.x * 0.19 + 3.0, c.y * 0.19 - 8.0, s + 653) - 0.5) * 0.5))
	var by_lip := rc < 3.5 and c.y > -184.5 and c.y < ValleyLandscapeBuilder.FALLS_LIP_Z + 1.0
	if by_lip or face:
		whole = 1.0
	if _h2(i, j, s + 657) > whole:
		return Vector2i(-1, -1)
	var u := hc * INV_CELL + (_h2(i, j, 83) - 0.4) * (9.0 if face and rc < 0.5 else 3.5)
	var top := cliff_bed(u)
	if by_lip and not face:
		top = maxi(top, 45 + int(_h2(i, j, 89) * 4.0))      # over the water: it ends between rock
	elif river < 2.5 and not face:
		top = maxi(top, int(round(h * INV_CELL)) + 1)
	if face:
		# Deep joints down the face, broken off from bed to bed.
		var lane := floorf((x + 1.2) / 3.5)
		if x + 1.2 - lane * 3.5 < 0.3 + 0.25 * _h2(int(lane), 3, 107) and _h2(int(lane), int(floor(float(top) / 9.0)), 109) > 0.3:
			top -= 7
		if top > int(water_level * INV_CELL) + 6 and _h2(i, j, 97) > 0.62:
			return Vector2i(top, Mat.MOSS * 4 + int(_h2(i, j, 101) * 4.0))      # a ledge with moss on it
	if whole < 0.75:
		top = maxi(top, int(round(h * INV_CELL)) + 1)       # a shoulder stands out of the slope, never in a hole of it
	var turf := rc > 4.0 and _h2(i, j, 97) > 0.35 + 0.4 * whole
	if turf:
		return Vector2i(top, Mat.LUSH * 4 + int(_h2(i, j, 101) * 4.0))
	if rc < _spray_reach(c.x, c.y, s):
		return Vector2i(top, Mat.WET * 4 + int(_h2(i, j, 103) * 3.0))
	return Vector2i(top, Mat.ROCK * 4 + int(_h2(i, j, 103) * 4.0))


static func _under_deck(x: float, z: float) -> bool:
	var c := ValleyLandscapeBuilder.BRIDGE_CENTER
	return absf(x - c.x) <= ValleyLandscapeBuilder.BRIDGE_HALF_LEN and absf(z - c.y) <= ValleyLandscapeBuilder.BRIDGE_HALF_W


## How much the ground at (x, z) is woodland floor, 0..1 (Belorgard's woods are drawn by hand; pages have their own).
func _forest_floor(x: float, z: float) -> float:
	var moss_dw := _sstep(58.0, 108.0, x) * _sstep(74.0, 122.0, z)
	var moss_n := _sstep(-85.0, -140.0, z)
	var moss_w := _sstep(-115.0, -165.0, x)
	return maxf(maxf(moss_dw, moss_n * 0.85), moss_w * 0.8)


## _material as it was before the natural slopes, for a journey begun on that ground (land_rev): not to be changed.
func _material_stepped(ci: int, cj: int, x: float, z: float, h: float, road: float, river: float, slope: float, unit: int, s: int, kind: int, hw: float, along_z: int) -> int:
	# Shade: soft 5-9 m fields drifting over ~30 m, with cell-stepped edges (never a per-patch checkerboard).
	var pi := ci >> 3
	var pj := cj >> 3
	var drift := ValleyLandscapeBuilder._vnoise(x * 0.035 + 11.0, z * 0.035 - 5.0, s + 401)
	var blob := ValleyLandscapeBuilder._vnoise(float(pi) * 0.31 + 3.0, float(pj) * 0.31 - 7.0, s + 77)
	var pr := blob * 0.7 + drift * 0.3
	var shade := clampi(int((pr - 0.2) * 6.6), 0, 3)
	var mat := Mat.MEADOW
	var vr := sqrt(x * x + z * z)
	var wet := river > 0.5 and h < water_level + 0.1
	if _in_falls(x, z) and h > water_level - 0.3 and river < 11.0 and z < ValleyLandscapeBuilder.FALLS_POOL_Z + 4.0:
		# Spray-soaked rock round the falls: dark, with moss in broad patches away from the water.
		mat = Mat.WET
		shade = 3 if river < 0.5 else (2 if blob > 0.55 else (1 if drift > 0.5 else 0))
	elif river <= 0.5 and h < water_level + 0.05:
		# The bed: silt in the deep channel, gravel on the shelves, in broad fields (it shows through the water).
		mat = Mat.SILT if h < water_level - 1.1 else Mat.GRAVEL
		shade = 1 + (shade >> 1)
	elif road < 0.0 and river > 0.5 and square_weight(x, z) <= 0.03:
		var lat := road + hw                              # distance from the centre line
		var edge := ValleyLandscapeBuilder._vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61)
		var town := vr < TOWN_R + 9.0 * (ValleyLandscapeBuilder._vnoise(x * 0.11, z * 0.11, s + 31) - 0.5)
		if town:
			if road > -0.25:
				mat = Mat.KERB
				shade = 2 if edge > 0.62 else 0
			else:
				mat = Mat.COBBLE_Z if along_z == 0 else Mat.COBBLE
				shade = 0
				if absf(lat - hw * 0.36) < 0.13:
					shade = 1                                 # wheel lines
				elif road > -1.0 and edge > 0.56:
					shade = 2                                 # moss creeping in from the kerb
		elif kind == 1:
			var worn := ValleyLandscapeBuilder._vnoise(x * 0.11, z * 0.11, s + 909)
			if road > -0.25 - 0.7 * edge * edge:
				mat = Mat.VERGE                               # ragged grass shoulder
			elif absf(lat - 1.0) < 0.26:
				mat = Mat.RUT
			elif lat < 0.5 and worn > 0.40:
				mat = Mat.VERGE                               # grassy crown between the ruts
			else:
				mat = Mat.DIRT
				shade = 1 + (shade >> 1)
		else:
			if road > -0.5 - 0.6 * edge:
				mat = Mat.VERGE
			elif lat < 0.75 and edge < 0.34:
				mat = Mat.RUT                                 # damp hollows along the worn middle
			else:
				mat = Mat.DIRT
				shade = 1 + (shade >> 1)
	elif square_weight(x, z) > 0.0:
		# The square: setts laid in concentric courses round the middle, a flagstone course every 3.5 m and a
		# flagged rim with moss in it.
		var ax := absf(x - SQUARE_C.x)
		var az := absf(z - SQUARE_C.y)
		var ring := int(maxf(ax, az) * 4.0)
		var sw := square_weight(x, z)
		if sw < 0.10 or posmod(ring, 14) == 13:
			mat = Mat.FLAG
			shade = 2 if (sw < 0.10 and blob > 0.52) else 0
		else:
			mat = Mat.COBBLE if az > ax else Mat.COBBLE_Z
			shade = 2 if (sw < 0.2 and blob > 0.6) else 0
	elif wet or (river < 2.5 and h < water_level + 0.6):
		mat = Mat.SAND if (h > water_level + 0.3 or blob > 0.5) else Mat.GRAVEL
		shade = 1 + (shade >> 1)
	elif unit >= 4 or slope > 0.95:
		mat = Mat.ROCK if (unit >= 6 or _h2(pi >> 1, pj >> 1, s + 9) > 0.35) else Mat.MOSS
	elif road < 0.9 and river > 0.5:
		mat = Mat.VERGE
	else:
		var q_d := Vector2(x - 12.0, z + 148.0).length()
		if q_d < 19.0:
			mat = Mat.SCREE if _h2(pi, pj, s + 13) > 0.3 else Mat.ROCK
		elif x > 74.0 and x < 176.0 and z > 22.0 and z < 84.0 and slope < 0.2:
			# Strip fields: 6 m lands running east-west, alternating crop and fallow, with a grass balk between.
			var land := int(floor((z - 22.0) / 6.0))
			var in_land := fposmod(z - 22.0, 6.0)
			if in_land < 0.5:
				mat = Mat.VERGE
			elif (land & 1) == 0:
				mat = Mat.STUBBLE
				shade = 1
			else:
				mat = Mat.SOIL
				shade = 1
		else:
			var forest := _forest_floor(x, z)
			var blotch := ValleyLandscapeBuilder._vnoise(x * 0.07 - 3.0, z * 0.07 + 8.0, s + 517)
			if forest > 0.3 + blotch * 0.45:
				mat = Mat.FOREST
			elif slope > 0.4:
				mat = Mat.DRY
			elif drift > 0.62:
				mat = Mat.LUSH
			elif drift < 0.3:
				mat = Mat.DRY
	return mat * 4 + shade


## How far from the river the spray of the falls blackens the rock. It was 11 m everywhere, and the edge of the dark stood on the hill as a clean
## arch: from across the river, a tunnel's mouth.
func _spray_reach(x: float, z: float, s: int) -> float:
	if land_rev < SPRAY_REV:
		return 11.0
	return 1.5 + 11.0 * ValleyLandscapeBuilder._vnoise(x * 0.17 + 4.0, z * 0.17 - 1.0, s + 83) + 5.0 * ValleyLandscapeBuilder._vnoise(x * 0.61 - 2.0, z * 0.61 + 5.0, s + 89)


## Where the shore's sand lies: in bays and tongues, a metre wide in one place and three in another (RegionPageField._page_material).
func _sandy(x: float, z: float, h: float, river: float, s: int) -> bool:
	if river >= 4.0 or h >= water_level + 1.3:
		return false
	var fr := ValleyLandscapeBuilder._vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61)
	var ff := ValleyLandscapeBuilder._vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911) - 0.5
	return river < 1.0 + 2.6 * fr + 0.7 * ff and h < water_level + 0.2 + 0.9 * fr + 0.3 * ff


func _material(ci: int, cj: int, x: float, z: float, h: float, road: float, river: float, slope: float, unit: int, s: int, kind: int, hw: float, along_z: int) -> int:
	# Shade: soft 5-9 m fields drifting over ~30 m, with cell-stepped edges (never a per-patch checkerboard).
	var pi := ci >> 3
	var pj := cj >> 3
	var drift := ValleyLandscapeBuilder._vnoise(x * 0.035 + 11.0, z * 0.035 - 5.0, s + 401)
	var blob := ValleyLandscapeBuilder._vnoise(float(pi) * 0.31 + 3.0, float(pj) * 0.31 - 7.0, s + 77)
	var pr := blob * 0.7 + drift * 0.3
	var shade := clampi(int((pr - 0.2) * 6.6), 0, 3)
	var mat := Mat.MEADOW
	var vr := sqrt(x * x + z * z)
	var wet := river > 0.5 and h < water_level + 0.1
	var by_shore := river < 2.5 and h < water_level + 0.6
	if _in_falls(x, z) and h > water_level - 0.3 and river < _spray_reach(x, z, s) and z < ValleyLandscapeBuilder.FALLS_POOL_Z + 4.0:
		# Spray-soaked rock round the falls: dark, with moss in broad patches away from the water.
		mat = Mat.WET
		shade = 3 if river < 0.5 else (2 if blob > 0.55 else (1 if drift > 0.5 else 0))
	elif river <= 0.5 and h < water_level + 0.05:
		# The bed: silt in the deep channel, gravel on the shelves, in broad fields (it shows through the water).
		mat = Mat.SILT if h < water_level - 1.1 else Mat.GRAVEL
		shade = 1 + (shade >> 1)
	elif road < 0.0 and river > 0.5 and square_weight(x, z) <= 0.03:
		var lat := road + hw                              # distance from the centre line
		var edge := ValleyLandscapeBuilder._vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61)
		var town := vr < TOWN_R + 9.0 * (ValleyLandscapeBuilder._vnoise(x * 0.11, z * 0.11, s + 31) - 0.5)
		if town:
			if road > -0.25:
				mat = Mat.KERB
				shade = 2 if edge > 0.62 else 0
			else:
				mat = Mat.COBBLE_Z if along_z == 0 else Mat.COBBLE
				shade = 0
				if absf(lat - hw * 0.36) < 0.13:
					shade = 1                                 # wheel lines
				elif land_rev < SPRAY_REV and road > -1.0 and edge > 0.56:
					shade = 2                                 # moss creeping in from the kerb
				elif land_rev >= SPRAY_REV and edge > 0.5 and road > -0.3 - 3.6 * (edge - 0.5) - 0.9 * (ValleyLandscapeBuilder._vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911) - 0.5):
					shade = 2                                 # as far as it is damp, not to a line a metre in
		elif kind == 1:
			var worn := ValleyLandscapeBuilder._vnoise(x * 0.11, z * 0.11, s + 909)
			var fray := ValleyLandscapeBuilder._vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911)
			var way := lat + (ValleyLandscapeBuilder._vnoise(x * 0.16 - 2.0, z * 0.16 + 5.0, s + 913) - 0.5) * 0.7 + (fray - 0.5) * 0.55
			if road > -0.05 - 1.1 * edge * edge - 0.9 * fray * fray:
				mat = Mat.VERGE                               # the grass eats into the road, never along a line
			elif absf(way - 1.0) < 0.14 + 0.18 * worn:
				mat = Mat.RUT                                 # ruts wander, widen and thin out
			elif way < 0.30 + 0.5 * fray and worn > 0.30 and fray > 0.30:
				mat = Mat.VERGE                               # tufts on the crown between them
			else:
				mat = Mat.DIRT
				shade = 1 + (shade >> 1)
		else:
			if road > -0.5 - 0.6 * edge:
				mat = Mat.VERGE
			elif lat < 0.75 and edge < 0.34:
				mat = Mat.RUT                                 # damp hollows along the worn middle
			else:
				mat = Mat.DIRT
				shade = 1 + (shade >> 1)
	elif square_weight(x, z) > 0.0:
		# The square: setts laid in concentric courses round the middle, a flagstone course every 3.5 m and a
		# flagged rim with moss in it.
		var ax := absf(x - SQUARE_C.x)
		var az := absf(z - SQUARE_C.y)
		var ring := int(maxf(ax, az) * 4.0)
		var sw := square_weight(x, z)
		if sw < 0.10 or posmod(ring, 14) == 13:
			mat = Mat.FLAG
			shade = 2 if (sw < 0.10 and blob > 0.52) else 0
		else:
			mat = Mat.COBBLE if az > ax else Mat.COBBLE_Z
			shade = 2 if (sw < 0.2 and blob > 0.6) else 0
	elif wet or (by_shore if land_rev < SPRAY_REV else (by_shore or slope <= 0.42) and _sandy(x, z, h, river, s)):
		mat = Mat.SAND if (h > water_level + 0.3 or blob > 0.5) else Mat.GRAVEL
		shade = 1 + (shade >> 1)
	elif slope > 0.42 and (river > 12.0 or slope > 1.25 or _in_falls(x, z)) and slope + (ValleyLandscapeBuilder._vnoise(x * 0.21 + 2.0, z * 0.21 - 6.0, s + 9) - 0.5) * 0.7 + (ValleyLandscapeBuilder._vnoise(x * 1.1 + z * 0.8, z * 1.1 - x * 0.8, s + 10) - 0.5) * 0.30 > 0.72:
		# Rock comes through where it is steep, in ribs with ragged edges, moss in what they leave between them and loose stone at
		# their rim. (It lay in squares of four metres, rock and moss by turns, a quilt on every bank.)
		var rib := ValleyLandscapeBuilder._vnoise(x * 0.17 - 8.0, z * 0.17 + 3.0, s + 11) * 0.7 + ValleyLandscapeBuilder._vnoise(x * 0.8 + z * 0.6, z * 0.8 - x * 0.6, s + 12) * 0.3
		mat = Mat.ROCK if (slope > 1.1 or rib > 0.43) and not by_shore else (Mat.SCREE if rib > 0.38 else Mat.MOSS)
	elif river > 0.5 and road < (0.9 if land_rev < SPRAY_REV else 0.3 + 1.1 * ValleyLandscapeBuilder._vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61) + 0.5 * (ValleyLandscapeBuilder._vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911) - 0.5)):      # (it ran along the road in a ruled band)
		mat = Mat.VERGE
	else:
		var q_d := Vector2(x - 12.0, z + 148.0).length()
		if q_d < 19.0:
			mat = Mat.SCREE if _h2(pi, pj, s + 13) > 0.3 else Mat.ROCK
		elif x > 74.0 and x < 176.0 and z > 22.0 and z < 84.0 and slope < 0.2:
			# Strip fields: 6 m lands running east-west, alternating crop and fallow, with a grass balk between.
			var land := int(floor((z - 22.0) / 6.0))
			var in_land := fposmod(z - 22.0, 6.0)
			if in_land < 0.5:
				mat = Mat.VERGE
			elif (land & 1) == 0:
				mat = Mat.STUBBLE
				shade = 1
			else:
				mat = Mat.SOIL
				shade = 1
		else:
			var forest := _forest_floor(x, z)
			var blotch := ValleyLandscapeBuilder._vnoise(x * 0.07 - 3.0, z * 0.07 + 8.0, s + 517)
			if forest > 0.3 + blotch * 0.45:
				mat = Mat.FOREST
			elif slope > 0.4 and (land_rev < SPRAY_REV or river > 18.0 or slope + (blotch - 0.5) * 1.6 + (drift - 0.5) * 0.8 > 1.0):
				mat = Mat.DRY                                 # by the water a slope is as green as its foot, with dry places in it
			elif drift > 0.62:
				mat = Mat.LUSH
			elif drift < 0.3:
				mat = Mat.DRY
	return mat * 4 + shade
