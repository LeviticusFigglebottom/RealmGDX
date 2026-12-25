extends RefCounted
## What flowers where, as a picture of the whole country from above: the colour and thickness of the flowers GroundCarpet would grow there,
## by the same drifts. shaders/include/bloom_far.gdshaderinc lays it into the ground's tint beyond the reach of the plants, so a meadow
## keeps its flowers to the horizon for one texture read. Made on one worker of low priority while the game runs already; nobody waits for it.
## Colours: `far` in data/themes/<theme>/lands/ground_plants.json, flower -> [colour, how much it shows].

const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")
const CELL_M := 4.0
const HOME_M := 256.0
const THICK := 0.42                   # strength of a full drift of the showiest flowers
const FADE_S := 3.0

var seed_val := 1
var size := 0
var rect := Rect2()
var ms := 0.0                         # what the worker took
var shown := 0.0                      # 0..1: it fades in once it stands
var _design: RegionDesign = null
var _country := false
var _nature: NatureDesign = null
var _basin := ""
const SHEETS := ["open", "lush", "dry"]      # one picture under the other, for the materials MEADOW, LUSH, DRY
var _lists: Array[Dictionary] = [{}, {}, {}]  # per sheet: biome id -> its list (GroundCarpet._prepare)
var _fey: Array = []
var _stark: Array = []
var _far := {}                        # flower -> [Color, weight]
var _bytes := PackedByteArray()
var _task := -1
var _stop := false
var _mats: Array[ShaderMaterial] = []
var flowering := 1.0                  # how much of them the season leaves (GroundCarpet)
var _laid := -1.0


## `habitats`: GroundCarpet's prepared lists by biome. `design`: null where no country lies round the valley.
func start(design: RegionDesign, nature: NatureDesign, p_seed: int, basin: String, habitats: Dictionary, data: Dictionary) -> void:
	_design = design
	_country = design != null
	_nature = nature
	seed_val = p_seed
	_basin = basin
	var moods: Dictionary = data.get("moods", {})
	_fey = moods.get("fey_in", [])
	_stark = moods.get("stark_in", [])
	var far: Dictionary = data.get("far", {})
	for k: String in far:
		var e: Array = far[k]
		_far[k] = [Color(String(e[0])), float(e[1])]
	for id: String in habitats:
		for k: int in SHEETS.size():
			_lists[k][id] = ((habitats[id] as Dictionary)[SHEETS[k]] as Array).filter(func(e: Array) -> bool: return _far.has(e[0]))
	rect = design.extent() if design != null else Rect2(-HOME_M, -HOME_M, HOME_M * 2.0, HOME_M * 2.0)
	size = int(ceil(rect.size.x / CELL_M))
	_bytes.resize(size * size * 4 * SHEETS.size())
	_task = WorkerThreadPool.add_task(_build, false, "far flowers")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_stop = true
		if _task >= 0:                    # written out: an object on its way out can no longer call itself
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1


func _build() -> void:
	var t0 := Time.get_ticks_usec()
	var ids: PackedStringArray = []         # the row of biomes under two rows of texels
	ids.resize(size / 2 + 1)
	var glades: PackedFloat32Array = []
	glades.resize(size / 2 + 1)
	for j in size:
		if _stop:
			return
		var z := rect.position.y + (float(j) + 0.5) * CELL_M
		for i in size:
			var x := rect.position.x + (float(i) + 0.5) * CELL_M
			if j % 2 == 0 and i % 2 == 0:
				ids[i / 2] = _list_at(x + CELL_M * 0.5, z + CELL_M * 0.5)
				glades[i / 2] = 0.62 + 0.45 * clampf(1.0 - _nature.glade_edge(x + CELL_M * 0.5, z + CELL_M * 0.5) / 3.0, 0.0, 1.0)
			for k: int in 3:
				var by: Dictionary = _lists[k]
				var list: Array = by.get(ids[i / 2], by[""])
				var c := bloom_of(list, x, z, glades[i / 2])
				var o := ((k * size + j) * size + i) * 4
				_bytes[o] = c.r8
				_bytes[o + 1] = c.g8
				_bytes[o + 2] = c.b8
				_bytes[o + 3] = c.a8
	ms = float(Time.get_ticks_usec() - t0) / 1000.0


## Whose meadow grows at (x, z): the biome's, or a mood's that lies over it.
func _list_at(x: float, z: float) -> String:
	if not _country or (absf(x) < HOME_M and absf(z) < HOME_M):
		return _basin
	var b := _design.biome_pick(x, z, 5)
	var id := String(_design.biome_ids[b]) if b >= 0 else ""
	var md := _nature.mood(x, z)
	if md.x > 0.5 and _fey.has(id):
		return "~fey"
	if md.y > 0.5 and _stark.has(id):
		return "~stark"
	return id


## The flowers of `list` at (x, z) as one colour (sRGB) and their thickness (a). The one that stands thickest there leads: red and blue
## side by side are not violet.
func bloom_of(list: Array, x: float, z: float, glade: float) -> Color:
	var r := 0.0
	var g := 0.0
	var b := 0.0
	var w := 0.0
	var thick := 0.0
	for e: Array in list:
		var f := float(e[2]) * 1.9
		var k := int(e[4])
		var n := VLB._vnoise(x * f + float(k) * 7.3, z * f - float(k) * 3.1, seed_val + 9200 + k)    # GroundCarpet.cell_plants
		var far: Array = _far[e[0]]
		var p := float(e[1]) * float(far[1]) * smoothstep(float(e[3]), float(e[3]) + 0.16, n)
		thick += p
		var lead := p * p + 0.0004          # a bare place still has a colour, for the texels between
		var c: Color = far[0]
		r += c.r * lead
		g += c.g * lead
		b += c.b * lead
		w += lead
	if w <= 0.0:
		return Color(0.5, 0.5, 0.4, 0.0)     # theme-lint: ok (the empty texel, alpha 0)
	return Color(r / w, g / w, b / w, clampf(thick * glade, 0.0, 1.0) * THICK)


## Main thread, each frame: hands the picture to the ground's materials once it stands, and lets it come up slowly.
func tick(dt: float, mats: Array) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var tex := ImageTexture.create_from_image(Image.create_from_data(size, size * SHEETS.size(), false, Image.FORMAT_RGBA8, _bytes))
		for m: Variant in mats:
			if m is ShaderMaterial:
				(m as ShaderMaterial).set_shader_parameter(&"bloom_map", tex)
				(m as ShaderMaterial).set_shader_parameter(&"bloom_on", true)
				_mats.append(m)
	elif (shown >= 1.0 and is_equal_approx(_laid, flowering)) or _mats.is_empty():
		return
	_laid = flowering
	shown = minf(shown + dt / FADE_S, 1.0)
	for m2 in _mats:
		m2.set_shader_parameter(&"bloom_rect", Vector4(rect.position.x, rect.position.y, float(size) * CELL_M, shown * flowering))


## True once the picture is whole.
func ready() -> bool:
	return ms > 0.0


## The picture for material `mat` at (x, z), for checks: colour and thickness.
func at(x: float, z: float, mat: int) -> Color:
	var i := clampi(int((x - rect.position.x) / CELL_M), 0, size - 1)
	var j := clampi(int((z - rect.position.y) / CELL_M), 0, size - 1)
	var o := ((clampi(mat, 0, 2) * size + j) * size + i) * 4
	return Color8(_bytes[o], _bytes[o + 1], _bytes[o + 2], _bytes[o + 3])     # theme-lint: ok (a texel read back, no colour of its own)
