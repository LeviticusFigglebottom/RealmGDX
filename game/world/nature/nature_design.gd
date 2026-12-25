class_name NatureDesign
extends RefCounted
## The woods' own plan: where the deer paths run, where the glades open, and what each glade holds. Trees, undergrowth,
## the ground plants, the set pieces and the small life all ask here, so they agree.
##
## Pure functions of the seed and the position (value noise and hashes, no state): any thread, any page, any order.
##  - a path is where a slow noise crosses its middle value: such lines never end in the middle of a wood, wind like
##    something walked, and join and part. Two families of them cross. PATH_HALF is half a rider's way.
##  - a glade is one round-ish opening per cell of a jittered GLADE_M lattice, where its cell's number allows one.

const GLADE_M := 94.0
const GLADE_SHARE := 0.80
const PATH_HALF := 1.55
const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")

var sd := 1


func _init(p_seed := 1) -> void:
	sd = p_seed


static func h2(ix: int, iz: int, s: int) -> float:
	var n: int = ix * 374761393 + iz * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0x7FFFFFFF) / 2147483647.0


func _vn(x: float, z: float, k: int) -> float:
	return VLB._vnoise(x, z, sd + k)


func _path_field(x: float, z: float, fam: int) -> float:
	var f := 0.0093 if fam == 0 else 0.0071
	var wob := (_vn(x * 0.045 + 3.0, z * 0.045 - 8.0, 8107 + fam) - 0.5) * 0.10
	return _vn(x * f + 17.0 * float(fam), z * f - 5.0, 8101 + fam * 13) - 0.5 + wob


## Metres from the middle of the nearest deer path (about: the field over its own slope), at most 99.
func path_dist(x: float, z: float) -> float:
	var best := 99.0
	for fam in 2:
		var v := _path_field(x, z, fam)
		if absf(v) > 0.09:
			continue
		var gx := _path_field(x + 1.5, z, fam) - v
		var gz := _path_field(x, z + 1.5, fam) - v
		var g := sqrt(gx * gx + gz * gz) / 1.5
		if g > 0.0008:                                   # a flat crest is a clearing's worth of nothing, not a path
			best = minf(best, absf(v) / g)
	return best


## The way the nearest path runs at a point (unit), ZERO away from paths.
func path_dir(x: float, z: float) -> Vector2:
	var best := 99.0
	var out := Vector2.ZERO
	for fam in 2:
		var v := _path_field(x, z, fam)
		var g := Vector2(_path_field(x + 1.5, z, fam) - v, _path_field(x, z + 1.5, fam) - v) / 1.5
		if g.length() > 0.0008 and absf(v) / g.length() < best:
			best = absf(v) / g.length()
			out = Vector2(-g.y, g.x).normalized()
	return out


## The glade of lattice cell (i, j): {pos, r, u, key}; empty when that cell has none. `u` is its own number 0..1
## (what it holds), `key` a seed for everything in it.
func glade_of(i: int, j: int) -> Dictionary:
	if h2(i, j, sd + 8201) > GLADE_SHARE:
		return {}
	var x := (float(i) + 0.22 + 0.56 * h2(i, j, sd + 8203)) * GLADE_M
	var z := (float(j) + 0.22 + 0.56 * h2(i, j, sd + 8205)) * GLADE_M
	return {"pos": Vector2(x, z), "r": lerpf(7.5, 17.0, pow(h2(i, j, sd + 8207), 1.4)), "u": h2(i, j, sd + 8209), "key": int(h2(i, j, sd + 8211) * 1.0e6) + 1, "i": i, "j": j}


func glades_in(r: Rect2) -> Array:
	var out: Array = []
	for j in range(int(floor(r.position.y / GLADE_M)), int(floor(r.end.y / GLADE_M)) + 1):
		for i in range(int(floor(r.position.x / GLADE_M)), int(floor(r.end.x / GLADE_M)) + 1):
			var g := glade_of(i, j)
			if not g.is_empty() and r.has_point(g["pos"]):
				out.append(g)
	return out


## Metres outside the nearest glade's ragged edge (negative inside).
func glade_edge(x: float, z: float) -> float:
	var best := 999.0
	var i0 := int(floor(x / GLADE_M - 0.5))
	var j0 := int(floor(z / GLADE_M - 0.5))
	for j in range(j0, j0 + 2):
		for i in range(i0, i0 + 2):
			var g := glade_of(i, j)
			if g.is_empty():
				continue
			var d := (g["pos"] as Vector2).distance_to(Vector2(x, z)) - float(g["r"])
			if d < best:
				best = d
	if best < 8.0:
		best += (_vn(x * 0.13, z * 0.13, 8301) - 0.5) * 7.0
	return best


## 0 on the open floor of a glade or on a path, 1 where the wood may stand.
func wood_open(x: float, z: float, path_half := PATH_HALF) -> float:
	if path_dist(x, z) < path_half:
		return 0.0
	return clampf(glade_edge(x, z) / 5.0, 0.0, 1.0)


## Dark, close places in a wood (0..1): thickets, low light, dead wood. Slow, some 90 m across.
func gloom(x: float, z: float) -> float:
	return smoothstep(0.52, 0.80, _vn(x * 0.011 - 40.0, z * 0.011 + 12.0, 8401) * 0.75 + _vn(x * 0.04, z * 0.04, 8403) * 0.25)


## How close the wood stands round a point, 0 open grove .. 1 shut stand. About 60 m across, so an hour's walk goes from one
## into the other and back; half and more of a wood is shut.
func stand(x: float, z: float) -> float:
	return smoothstep(0.36, 0.54, _vn(x * 0.0165 + 15.0, z * 0.0165 + 44.0, 8451) * 0.8 + _vn(x * 0.06, z * 0.06, 8453) * 0.2)


## A window on the view along a road: 1 where trees keep back, for 30 to 60 m now and then.
func vista(x: float, z: float) -> float:
	return 1.0 - smoothstep(0.27, 0.35, _vn(x * 0.0125 + 21.0, z * 0.0125 - 14.0, 8701))


## The age of the wood round a point, 0 young .. 1 ancient. Slow, some 150 m across.
func age(x: float, z: float) -> float:
	return clampf((_vn(x * 0.0068 + 60.0, z * 0.0068 - 33.0, 8501) - 0.5) * 1.9 + 0.5, 0.0, 1.0)


## The mood of a place: x how fey (glowing glades, blossom, wisps), y how stark (dead wood, thorn, silence), 0..1 each,
## never both. Patches that come on over 30 m; the biomes where each may lie are data's. The stark ones are some 90 to 160 m across;
## a fey one is some 50 m across and whole, and there are two or so to a square kilometre: one in a great while, not a land's dress.
func mood(x: float, z: float) -> Vector2:
	var n := _vn(x * 0.0082 + 71.0, z * 0.0082 - 27.0, 8901) * 0.86 + _vn(x * 0.05, z * 0.05, 8903) * 0.14
	var fey := smoothstep(0.77, 0.83, n)
	if fey > 0.0:
		fey *= smoothstep(0.70, 0.76, _vn(x * 0.0034 - 19.0, z * 0.0034 + 58.0, 8905))
	return Vector2(fey, smoothstep(0.265, 0.20, n))
