extends "res://world/region/region_planner.gd"
## The region planner with a clock on its steps (the planner itself may not read one): `split`, in milliseconds.

var split := {}


func _timed(what: String, f: Callable) -> Variant:
	var t0 := Time.get_ticks_usec()
	var out: Variant = f.call()
	split[what] = int(split.get(what, 0)) + (Time.get_ticks_usec() - t0) / 1000
	return out


func _build_elevation() -> void:
	_timed("ground", func() -> void: super._build_elevation())


func _build_biomes() -> Dictionary:
	return _timed("lands", func() -> Dictionary: return super._build_biomes())


func _place_hamlets(f: Dictionary) -> Array:
	return _timed("places", func() -> Array: return super._place_hamlets(f))


func _build_roads(h: Array) -> Dictionary:
	return _timed("roads", func() -> Dictionary: return super._build_roads(h))


func _place_sites(f: Dictionary, h: Array, net: Dictionary) -> Array:
	return _timed("dungeons", func() -> Array: return super._place_sites(f, h, net))


func _choose_lands(a: Array, b: PackedFloat64Array, c: float, d: float, e: String, f: bool) -> Array:
	return _timed("lands.choose", func() -> Array: return super._choose_lands(a, b, c, d, e, f))


func _biome_scores(d: Dictionary, w: float, fidelity: float, patch_wl: float, stride: int, into: Variant, fits: Variant = null, quality: Variant = null) -> void:
	_timed("lands.scores", func() -> void: super._biome_scores(d, w, fidelity, patch_wl, stride, into, fits, quality))


func _give_back(a: PackedInt32Array, b: Array, c: PackedFloat64Array, d: Array, e: PackedByteArray, f: int, g: PackedByteArray) -> void:
	_timed("lands.give", func() -> void: super._give_back(a, b, c, d, e, f, g))


func _wear_back(a: PackedInt32Array, b: int, c: int, d: PackedByteArray, e: PackedByteArray, less := PackedInt32Array()) -> void:
	_timed("lands.wear", func() -> void: super._wear_back(a, b, c, d, e, less))


func _whole_pieces(a: PackedInt32Array, b: int, c: int, d: PackedByteArray, e: PackedByteArray, f: float) -> void:
	_timed("lands.whole", func() -> void: super._whole_pieces(a, b, c, d, e, f))


func _pieces(a: PackedInt32Array, b: int) -> PackedInt32Array:
	return _timed("lands.pieces", func() -> PackedInt32Array: return super._pieces(a, b))


func _blend(a: PackedInt32Array, b: int, c: int, d: PackedInt32Array) -> PackedByteArray:
	return _timed("lands.blend", func() -> PackedByteArray: return super._blend(a, b, c, d))
