class_name EarthStrata
extends RefCounted
## What lies under the walked ground (lane DG, docs/cloud/dg/EARTH.md): the material of any 0.25 m cell, as a pure
## function of the world's seed, the cell and the ground above it. Nothing is stored, so a world costs nothing until
## somebody digs. Every function is static, typed and free of state: workers call them.
##
## Down from the grass: turf, a few cells of earth, clay in places, then stone. Bare rock is stone from the top, a
## sandy bank is sand first. Ore runs through the stone in veins: a vein is where two slow fields cross, so it is a
## line one can follow and not a scatter; the stone beside it is stained, which tells a digger that he is near.

const F := preload("res://world/grammar/voxel_terrain_field.gd")

const AIR := 0
const TURF := 1
const EARTH := 2
const CLAY := 3
const SAND := 4
const GRAVEL := 5
const STONE := 6
const STAINED := 7
const ORE_RED := 8
const ORE_PALE := 9
const COAL := 10
const PALED := 11                     # the bleached stone beside pale ore
## Blocks set by hand (the one simple block of the brief): earth, wood and stone.
const SET_EARTH := 16
const SET_WOOD := 17
const SET_STONE := 18
const MAX_ID := 18
## The key of each in data/ai/earth.json.
const NAMES := {
	TURF: "turf", EARTH: "earth", CLAY: "clay", SAND: "sand",
	GRAVEL: "gravel", STONE: "stone", STAINED: "stained", ORE_RED: "red_ore",
	ORE_PALE: "pale_ore", COAL: "coal", PALED: "paled", SET_EARTH: "set_earth",
	SET_WOOD: "set_wood", SET_STONE: "set_stone",
}

const VEIN_HALF := 0.050             # half width of a vein in each field
const STAIN_HALF := 0.115            # ... and of the stained stone round it
const VEIN_SCALE := 1.0 / 13.0       # a vein bends over about 3 m
const PALE_DEPTH := 12             # pale ore lies at least this many cells down
const FIELD_CLASS := {               # what the surface tells of the ground: 0 turf over earth, 1 earth, 2 sand, 3 gravel, 4 rock
	F.Mat.MEADOW: 0, F.Mat.LUSH: 0, F.Mat.DRY: 0, F.Mat.FOREST: 0, F.Mat.VERGE: 0, F.Mat.STUBBLE: 0, F.Mat.MOSS: 0,
	F.Mat.DIRT: 1, F.Mat.RUT: 1, F.Mat.SOIL: 1, F.Mat.YARD: 1, F.Mat.MUD: 1, F.Mat.SILT: 1,
	F.Mat.SAND: 2, F.Mat.GRAVEL: 3, F.Mat.SCREE: 3, F.Mat.COBBLE: 3, F.Mat.COBBLE_Z: 3, F.Mat.FLAG: 3, F.Mat.KERB: 3,
	F.Mat.ROCK: 4, F.Mat.WET: 4,
}


static func hash3(x: int, y: int, z: int, s: int) -> float:
	var h: int = (x * 374761393 + y * 668265263 + z * 1274126177 + s * 1103515245) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 15)) * 668265263) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffffff) / 16777215.0


## Smooth value noise in 0..1.
static func noise3(x: float, y: float, z: float, s: int) -> float:
	var ix: int = floori(x)
	var iy: int = floori(y)
	var iz: int = floori(z)
	var fx: float = x - float(ix)
	var fy: float = y - float(iy)
	var fz: float = z - float(iz)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var a: float = lerpf(hash3(ix, iy, iz, s), hash3(ix + 1, iy, iz, s), fx)
	var b: float = lerpf(hash3(ix, iy, iz + 1, s), hash3(ix + 1, iy, iz + 1, s), fx)
	var c: float = lerpf(hash3(ix, iy + 1, iz, s), hash3(ix + 1, iy + 1, iz, s), fx)
	var d: float = lerpf(hash3(ix, iy + 1, iz + 1, s), hash3(ix + 1, iy + 1, iz + 1, s), fx)
	return lerpf(lerpf(a, b, fz), lerpf(c, d, fz), fy)


## How many cells of loose ground lie over the stone in this column.
static func soil_cells(cx: int, cz: int, cls: int, s: int) -> int:
	var n: float = noise3(float(cx) / 48.0, 0.5, float(cz) / 48.0, s + 11)
	match cls:
		4:
			return 0
		3:
			return 1 + int(n * 3.0)
		2:
			return 4 + int(n * 6.0)
		_:
			return 4 + int(n * 7.0)


## The distance of a cell from the nearest vein, in the fields' own measure: under VEIN_HALF is ore.
static func vein_at(cx: int, cy: int, cz: int, s: int) -> float:
	var x: float = float(cx) * VEIN_SCALE
	var y: float = float(cy) * VEIN_SCALE
	var z: float = float(cz) * VEIN_SCALE
	var a: float = absf(noise3(x, y * 1.4, z, s + 101) - 0.5)
	if a >= STAIN_HALF:
		return a
	return maxf(a, absf(noise3(x + 37.3, y * 1.4 - 11.7, z + 5.1, s + 211) - 0.5))


## The material of the natural ground at a cell. `top`: the column's ground height in cells (the first air cell),
## `ground`: the field's material there (VoxelTerrainField.Mat). `lodes`: the ore bodies near it; they come before all else.
static func natural(cx: int, cy: int, cz: int, top: int, ground: int, s: int, lodes: Array[EarthLode] = []) -> int:
	if cy >= top:
		return AIR
	for l: EarthLode in lodes:
		var k0: int = l.at(cx, cy, cz)
		if k0 > 0:
			return l.ore if k0 == 2 else (STAINED if l.ore == ORE_RED else PALED)
	var depth: int = top - 1 - cy
	var cls: int = FIELD_CLASS.get(ground, 0)
	var soil: int = soil_cells(cx, cz, cls, s)
	if depth < soil:
		if cls == 0 and depth == 0:
			return TURF
		if cls == 2:
			return SAND
		if cls == 3:
			return GRAVEL
		if depth >= 3 and noise3(float(cx) / 20.0, float(cy) / 9.0, float(cz) / 20.0, s + 23) > 0.56:
			return CLAY
		return EARTH
	var v: float = vein_at(cx, cy, cz, s)
	if v < VEIN_HALF:
		var k: float = noise3(float(cx) / 90.0, float(cy) / 60.0, float(cz) / 90.0, s + 307)
		if k > 0.66 and depth >= PALE_DEPTH:
			return ORE_PALE
		return ORE_RED
	return STAINED if v < STAIN_HALF else STONE


static func is_ore(m: int) -> bool:
	return m >= ORE_RED and m <= COAL


static func is_loose(m: int) -> bool:
	return (m >= TURF and m <= GRAVEL) or m == SET_EARTH
