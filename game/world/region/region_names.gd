class_name RegionNames
extends RefCounted
## What the district banner calls a place in the country round Belorgard (docs/slice/b1/READERS.md section 4), from
## the region plan and data/world/region_names.json. Belorgard's square keeps its own districts (ValleyWorld asks
## the landscape there); this answers everywhere else, for any world position, loaded or not.
##
## In this order: near a hamlet (within NEAR_HAMLET_M of its pad) the hamlet's name; past the plan's bounds the rise
## to the mountains on that side; by the river its banks; on a highroad that road; else a name for the stretch of
## country, from the dominant biome there. A stretch is the region of one seeded point of a jittered 400 m lattice
## (organic edges, not squares), so a district keeps its name over hundreds of metres.
##
## `name_near(x, z, prev)` keeps `prev` while it is still the name somewhere within HOLD_M of (x, z): a rider crossing
## an edge sees one change, and the banner does not flicker along it. Every choice is a pure function of the world
## seed, the plan and the position (RealmRng), so every machine and every player sees the same names.

const NAMES_REL := "world/region_names.json"
const STRETCH_M := 400.0              # the lattice of country stretches
const NEAR_HAMLET_M := 80.0           # a hamlet's name reaches this far past its pad
const RIVER_M := 18.0                 # the river's banks: this far from the water's edge
const ROAD_M := 6.0                   # a highroad: this far from its bed's edge
const HOLD_M := 40.0                  # the banner keeps its name while it holds this close
const LOOK_M := 4.0                   # names are looked up at the centre of this grid (and remembered there)
const MEMO_MAX := 1024
const _SALT_STRETCH := 0x5157
const _SALT_RIVER := 0x5158
const _SALT_ROAD := 0x5159
const _SALT_RISE := 0x515A
const _SALT_HAMLET := 0x515B

var design: RegionDesign = null
var seed_val := 1
var places: Array[Dictionary] = []   # {pos: Vector2, radius_m: float, name: String}, outlying hamlets only
var _data: Dictionary = {}
var _memo := {}                       # "cell x, cell z|prev" -> name (a pure function of its key, so safe to share)


## `hamlets`: {pos: Vector2, radius_m, name} per outlying hamlet; a hamlet with no name gets one from the table.
func setup(p_design: RegionDesign, p_seed: int, hamlets: Array) -> void:
	design = p_design
	seed_val = p_seed
	var raw: Variant = DataRoot.load_json(NAMES_REL)
	_data = raw if raw is Dictionary else {}
	places.clear()
	var k := 0
	for h_v: Variant in hamlets:
		var h := h_v as Dictionary
		var nm := String(h.get("name", "")).strip_edges()
		if nm == "":
			nm = _pick(_list("hamlets"), k * 131 + 7, _SALT_HAMLET)
		places.append({"pos": h["pos"] as Vector2, "radius_m": float(h.get("radius_m", 0.0)), "name": nm})
		k += 1


## The name at (x, z), keeping `prev` while it holds within HOLD_M (the banner's hysteresis). Looked up at the centre
## of the LOOK_M cell holding (x, z) and remembered, so a banner asking every frame pays a dictionary lookup.
func name_near(x: float, z: float, prev: String = "") -> String:
	var ci := floori(x / LOOK_M)
	var cj := floori(z / LOOK_M)
	var key := "%d,%d|%s" % [ci, cj, prev]
	if _memo.has(key):
		return String(_memo[key])
	if _memo.size() >= MEMO_MAX:
		_memo.clear()
	var n := _hold((float(ci) + 0.5) * LOOK_M, (float(cj) + 0.5) * LOOK_M, prev)
	_memo[key] = n
	return n


func _hold(x: float, z: float, prev: String) -> String:
	var n := name_at(x, z)
	if prev == "" or n == prev:
		return n
	for i in 8:
		var a := float(i) * TAU / 8.0
		if name_at(x + cos(a) * HOLD_M, z + sin(a) * HOLD_M) == prev:
			return prev
	return n


## The name at (x, z), with no memory.
func name_at(x: float, z: float) -> String:
	if design == null:
		return ""
	var p := Vector2(x, z)
	for h: Dictionary in places:
		if p.distance_to(h["pos"] as Vector2) - float(h["radius_m"]) <= NEAR_HAMLET_M:
			return String(h["name"])
	if maxf(absf(x), absf(z)) > design.half:
		return _sided(_list("rise"), x, z, _SALT_RISE)
	if design._query_river_info(x, z).x <= RIVER_M:
		return _pick(_list("river"), 0, _SALT_RIVER)
	var rd := design._query_road_info(x, z)
	if rd.x <= ROAD_M and int(rd.y) == 1:
		return _sided(_list("highroad"), x, z, _SALT_ROAD)
	var bid := design.biome_at(x, z)
	var lst: Array = (_data.get("biomes", {}) as Dictionary).get(bid, []) as Array
	if lst.is_empty():
		var own := preload("res://world/region/land_rows.gd").name_of(bid)      # a pack's land without a list goes by its own name
		lst = [own] if own != "" else _list("default")
	return _pick(lst, _stretch(x, z), _SALT_STRETCH + bid.hash() % 997)


## Every name the table can give (the tests check none is one of Belorgard's).
func all_names() -> Array[String]:
	var out: Array[String] = []
	for key in ["hamlets", "river", "highroad", "rise", "default"]:
		for n_v: Variant in _list(key):
			out.append(String(n_v))
	for lst: Variant in (_data.get("biomes", {}) as Dictionary).values():
		for n_v: Variant in (lst as Array):
			out.append(String(n_v))
	for h in places:
		out.append(String(h["name"]))
	return out


func _list(key: String) -> Array:
	var v: Variant = _data.get(key, [])
	return v as Array if v is Array and not (v as Array).is_empty() else ["The Wild Country"]


func _pick(lst: Array, entity: int, salt: int) -> String:
	return String(lst[RealmRng.draw_int_range(seed_val, entity, RealmRng.STREAM_GEN_NAME, salt, 0, 0, lst.size() - 1)])


## One name per side of the valley (the larger of |x| and |z| decides), different on each side.
func _sided(lst: Array, x: float, z: float, salt: int) -> String:
	var side := (0 if x > 0.0 else 2) if absf(x) >= absf(z) else (1 if z > 0.0 else 3)
	var base := RealmRng.draw_int_range(seed_val, 0, RealmRng.STREAM_GEN_NAME, salt, 0, 0, lst.size() - 1)
	return String(lst[(base + side) % lst.size()])


## The stretch of country (x, z) lies in: the nearest seeded point of a jittered STRETCH_M lattice, as an entity id.
func _stretch(x: float, z: float) -> int:
	var ci := floori(x / STRETCH_M)
	var cj := floori(z / STRETCH_M)
	var best := 0
	var bd := INF
	for dj in range(-1, 2):
		for di in range(-1, 2):
			var i := ci + di
			var j := cj + dj
			var e := (i + 512) * 1024 + (j + 512)
			var px := (float(i) + RealmRng.draw_float_range(seed_val, e, RealmRng.STREAM_GEN_NAME, _SALT_STRETCH, 1, 0.15, 0.85)) * STRETCH_M
			var pz := (float(j) + RealmRng.draw_float_range(seed_val, e, RealmRng.STREAM_GEN_NAME, _SALT_STRETCH, 2, 0.15, 0.85)) * STRETCH_M
			var d := (px - x) * (px - x) + (pz - z) * (pz - z)
			if d < bd:
				bd = d
				best = e
	return best
