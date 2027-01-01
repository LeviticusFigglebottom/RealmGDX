extends RefCounted
## The ground of the map: the real one, read once on a worker and drawn once into a texture that is kept.
## A sheet is a square of country. "valley": Belorgard's 512 m. "country": the whole plan, region on only. "land:<side>:<x>:<z>":
## a part of the country in a finer hand, made where he looks closely (finer()) and let go again: the chart is one map, its
## sheets lie on one another like a surveyor's.
## Workers read heights, the water's edge and the woods into two small images, and one of them makes the penman's strokes
## (hachures, trees, walls, roads, bridges, houses) as one coloured mesh in sheet metres. The main thread only hands
## both over; chart_ground.gdshader lays paper, relief, water and fields under the strokes in a SubViewport.
## The quarters of a place (`rec["quarters"]`, docs/cloud/QUARTERS.md) lie under its ways and houses: each a pale wash, in a place of
## several with a broken line round it and its name across it, on the finest sheets alone. Drawn into the sheet, they are hidden
## with it where he has not been. A hamlet is one quarter: its ground is tinted, its name says the rest.
## Other names, the hero, the goal and what he has not seen are drawn live over it (chart_canvas.gd).

const Towns := preload("res://world/settlement/settlement_planner.gd")
const NODE := "ChartGround"
const TEX := 2048
const N := 257                        # samples a side
const SHADER := preload("res://ui/map/chart_ground.gdshader")
const TABLE := "lands/chart.json"

static var INK: Color:
	get: return ink("ink")
static var _inks := {}

## The sides of the finer sheets, metres, and how many are kept at once besides the whole and home.
## Each is half as broad as the one before, so that at every nearness a stroke of the sheet is about a stroke on the glass.
const FINER_M: Array[float] = [2304.0, 1152.0, 576.0, 288.0, 144.0]
const UNDER := 2                       # of the finest sheet for a view, and so many less one broader ones, that come first and serve meanwhile
const KEPT := 7
const TREES_M := 3.4                   # no two trees nearer: closer by, the same wood is not drawn thicker
const QUARTERS_M := 1200.0              # a town's quarters, on a sheet no broader than this
const DOORS_M := 600.0                 # a sheet no broader than this shows the doors
const LANDS := &"chart_lands"
const NAME_FONT := "res://fonts/IMFellEnglishSC-Regular.ttf"
const NAMES_M: Array[float] = [13.0, 11.0, 9.5, 8.0, 7.0, 6.0]      # how tall a quarter's name may be written, the best first

signal drawn

var kind := "valley"
var rect := Rect2(-256, -256, 512, 512)      # world metres (x, z)
var texture: ViewportTexture = null          # the drawn sheet, null until it is there
var ready := false                           # read and drawn (headless: read)
var heights := PackedFloat32Array()          # N x N
var waters := PackedFloat32Array()           # N x N: metres to the water's edge, negative in it
var roads: Array[Dictionary] = []            # {pts: PackedVector2Array, half, rank (1 highroad, 2 lane or trail)}
var houses: Array[Rect2] = []                # footprints, world metres
var streets: Array[Dictionary] = []          # the ways inside the towns that are no roads of the country: {pts, half}
var quarters: Array[Dictionary] = []         # {id, kind, place, poly, name, font_m, at, turn}: what lies on this sheet; no `at`: no room for its name
var build_ms := 0.0                          # from its beginning until the workers are done
var hand_ms := 0.0                           # on the main thread
var _washes := {}                            # a quarter's kind -> its wash, "" for all others
var _name_font: Font = null
var _col: Dictionary[String, Color] = {}     # the inks, looked up before the worker starts
var _world: ValleyWorld = null               # the main thread's: it may be gone before the worker is done
var _root_hooked: Node = null                # root viewport whose tree_exiting is connected to _end while workers run
var _ls: ValleyLandscapeBuilder = null       # the worker's own hold on what it reads, let go in _forget
var _design: RegionDesign = null
var _bands: Array = []                       # row -> [heights, waters, wood, field]
var _mask := PackedByteArray()
var _relief := PackedByteArray()
var _samples := -1                           # the rows' group, then
var _task := -1                              # the pen's
var _gone := false                           # its valley went while it was drawn: the workers stop at their next step, and it is never `ready`
var _t0 := 0
var _vp: SubViewport = null
var _wood := PackedFloat32Array()
var _field := PackedFloat32Array()
var _v := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
var _split := 0                              # the strokes before it lie under the quarters' names, those after it over them


## `colour(id)`, looked up once.
static func ink(id: String) -> Color:
	if not _inks.has(id):
		_inks[id] = colour(id)
	return _inks[id]


static func colour(id: String) -> Color:
	return Color(String((ThemeData.table(TABLE)["colours"] as Dictionary)[id]))


## The world's sheet of this kind, its reading started; null when there is no such country.
static func of(world: ValleyWorld, p_kind := "valley") -> RefCounted:
	if not is_instance_valid(world) or world.landscape == null or (p_kind == "country" and world.region == null):
		return null
	var key := StringName("chart_" + p_kind)
	if world.landscape.has_meta(key):
		return world.landscape.get_meta(key)
	var g: RefCounted = load("res://ui/map/chart_ground.gd").new()
	g.call(&"_start", world, p_kind)
	world.landscape.set_meta(key, g)
	return g


## Which finer sheets belong under `view`, the broad ones first: [kind, rect]. Pure.
static func finer_for(view: Rect2, whole: Rect2) -> Array[Array]:
	var out: Array[Array] = []
	for side: float in FINER_M:
		if side > whole.size.x * 0.8 or view.size.x > side * 0.95:
			continue
		var step := side * 0.25
		var c := (view.get_center() / step).round() * step
		c = c.clamp(whole.position + Vector2.ONE * side * 0.5, whole.end - Vector2.ONE * side * 0.5)
		out.append(["land:%d:%d:%d" % [int(side), roundi(c.x), roundi(c.y)], Rect2(c - Vector2.ONE * side * 0.5, Vector2.ONE * side)])
	return out.slice(-UNDER)


## The finer sheets to lay under `view`, broad ones first; those that are missing are begun, one at a time. [] without a country.
static func finer(world: ValleyWorld, view: Rect2) -> Array[RefCounted]:
	var out: Array[RefCounted] = []
	if not is_instance_valid(world) or world.region == null or world.landscape == null:
		return out
	var whole := of(world, "country")
	var kept: Array = world.landscape.get_meta(LANDS, [])
	world.landscape.set_meta(LANDS, kept)
	var home := of(world, "valley")
	var busy: bool = not whole.ready or not home.ready or kept.any(func(g: RefCounted) -> bool: return not g.ready)
	for w: Array in finer_for(view, whole.rect):
		var at := kept.find_custom(func(g: RefCounted) -> bool: return g.kind == w[0])
		if at >= 0:
			kept.append(kept.pop_at(at))                 # looked at last, let go last
		elif not busy:
			var g: RefCounted = load("res://ui/map/chart_ground.gd").new()
			g.call(&"_start", world, w[0])
			kept.append(g)
			busy = true
	while kept.size() > KEPT and kept[0].ready:
		kept.pop_front().let_go()
	for g: RefCounted in kept:                        # one beside the wanted one serves until that is drawn
		if g.rect.intersects(view) and view.size.x < g.rect.size.x * 1.4:
			out.append(g)
	if home.rect.intersects(view) and (view.size.x < home.rect.size.x * 2.2 or not whole.ready):
		out.append(home)
	out.sort_custom(func(a: RefCounted, b: RefCounted) -> bool: return a.rect.size.x > b.rect.size.x)
	return out


func let_go() -> void:
	texture = null
	if is_instance_valid(_vp):
		_vp.queue_free()
	_vp = null


func _start(world: ValleyWorld, p_kind: String) -> void:
	kind = p_kind
	_world = world
	_ls = world.landscape
	_design = world.region.design if kind != "valley" else null
	for id: String in ["road", "hedge", "roof", "thatch", "leaf", "quarter_ink"]:
		_col[id] = colour(id)
	_washes = ThemeData.table(TABLE).get("quarters", {})
	_name_font = load(NAME_FONT)
	if kind == "country":
		var h := world.region.design.half
		rect = Rect2(-h, -h, h * 2.0, h * 2.0)
	elif kind.begins_with("land:"):
		var q := kind.split_floats(":")
		rect = Rect2(q[2] - q[1] * 0.5, q[3] - q[1] * 0.5, q[1], q[1])
	_t0 = Time.get_ticks_usec()
	_bands.resize(N)
	_samples = WorkerThreadPool.add_group_task(_read_row, N, -1, false, "the map's ground, row by row")      # then _read, once all rows are there # l10n: ok (the task's name)
	world.get_tree().process_frame.connect(_poll)
	if not planted_left:
		var rt := world.get_tree().root
		if rt != null and not rt.tree_exiting.is_connected(_end):
			rt.tree_exiting.connect(_end)
			_root_hooked = rt


## The game ends straight out of the valley: no frame comes any more in which _poll could see it. The workers stop at their next step
## and are waited for, and the landscape is let go: it holds this sheet and the sheet holds it, so neither would ever go by itself.
func _end() -> void:
	_gone = true
	if _samples >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_samples)
		_samples = -1
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	_forget()


static var planted_left := false             # tests only: the ending game leaves the sheets at work, as before


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _samples >= 0:
			WorkerThreadPool.wait_for_group_task_completion(_samples)
		if _task >= 0:
			WorkerThreadPool.wait_for_task_completion(_task)
		if is_instance_valid(_vp):
			_vp.queue_free()                          # its picture hangs in the world's node, which outlives a load


func to_sheet(p: Vector2) -> Vector2:
	return (p - rect.position) / rect.size


func _at(arr: PackedFloat32Array, p: Vector2) -> float:
	var q := (to_sheet(p) * float(N - 1)).clamp(Vector2.ZERO, Vector2(N - 1.001, N - 1.001))
	var i := int(q.x)
	var j := int(q.y)
	var f := q - Vector2(i, j)
	return lerpf(lerpf(arr[j * N + i], arr[j * N + i + 1], f.x), lerpf(arr[(j + 1) * N + i], arr[(j + 1) * N + i + 1], f.x), f.y)


func height_at(p: Vector2) -> float:
	return _at(heights, p)


func water_at(p: Vector2) -> float:
	return _at(waters, p)


func _slope(p: Vector2, d: float) -> Vector2:
	return Vector2(height_at(p + Vector2(d, 0)) - height_at(p - Vector2(d, 0)), height_at(p + Vector2(0, d)) - height_at(p - Vector2(0, d))) / (2.0 * d)


# ------------------------------------------------------------------ the worker

func _read() -> void:
	if _gone:
		return
	var ls := _ls
	var design := _design
	for b: Array in _bands:
		heights.append_array(b[0])
		waters.append_array(b[1])
		_wood.append_array(b[2])
		_field.append_array(b[3])
	_bands.clear()
	_mask.resize(N * N * 3)
	var reach := _reach()
	for k in N * N:
		_mask[k * 3] = int(clampf(waters[k] / reach * 0.5 + 0.5, 0.0, 1.0) * 255.0)
		_mask[k * 3 + 1] = int(clampf(_wood[k], 0.0, 1.0) * 255.0)
		_mask[k * 3 + 2] = int(_field[k] * 255.0)
	_relief = heights.to_byte_array()
	_read_ways(ls, design)
	for step: Callable in [_draw_fields.bind(ls), _draw_hachures, _draw_quarters.bind(design), _draw_roads, func() -> void: _split = _i.size(), _draw_houses.bind(ls, design), _draw_trees]:
		if _gone:
			return
		step.call()
	build_ms = (Time.get_ticks_usec() - _t0) / 1000.0


## Metres of water's distance either side that the mask holds.
func _reach() -> float:
	return rect.size.x / 32.0


## One row of samples, into its own arrays: many rows are read at once.
func _read_row(j: int) -> void:
	if _gone:
		return
	var h := PackedFloat32Array()
	var w := PackedFloat32Array()
	var wood := PackedFloat32Array()
	var field := PackedFloat32Array()
	h.resize(N)
	w.resize(N)
	wood.resize(N)
	field.resize(N)
	var step := rect.size.x / float(N - 1)
	var z := rect.position.y + j * step
	for i in N:
		var x := rect.position.x + i * step
		var b: Dictionary
		if _design:
			h[i] = _design.sample_height(x, z)
			w[i] = _design._query_river_info(x, z).x
			b = _design.sample_biome(x, z)
		else:
			x = clampf(x, -255.9, 255.9)
			z = clampf(z, -255.9, 255.9)
			h[i] = _ls.voxel_field.height_at(x, z)
			w[i] = _ls.voxel_field.river_edge_at(x, z)
			b = _ls.sample_biome(x, z)
			field[i] = 1.0 if x > 78.0 and x < 172.0 and z > 26.0 and z < 80.0 else 0.0      # the wheat (ValleyLandscapeBuilder.sample_biome)
		wood[i] = float(b["forest_weight"]) if bool(b["building_clear"]) else 0.0
	_bands[j] = [h, w, wood, field]


func _read_ways(ls: ValleyLandscapeBuilder, design: RegionDesign) -> void:
	for id: String in ls.road_splines:
		var hw := 2.3
		var rank := 2
		for s: Dictionary in ls._road_segments:
			if (s["a"] as Vector2) == (ls.road_splines[id] as PackedVector2Array)[0] and (s["b"] as Vector2) == (ls.road_splines[id] as PackedVector2Array)[1]:
				hw = float(s["hw"])
				rank = int(s["kind"])
		roads.append({"pts": ls.road_splines[id], "half": hw, "rank": rank})
	if design:
		for id: String in design.road_ids:
			var rank: int = int(design.road_kinds[id])
			roads.append({"pts": design.road_splines[id] as PackedVector2Array, "half": 3.0 if rank == 1 else 2.0, "rank": rank})
	for r: Dictionary in roads:
		var box := Rect2((r["pts"] as PackedVector2Array)[0], Vector2.ZERO)
		for p: Vector2 in r["pts"]:
			box = box.expand(p)
		r["box"] = box


func _rand(i: int, j: int, s: int) -> float:
	return ValleyLandscapeBuilder._hash2(i, j, s)


## The width of a stroke, in sheet metres, from texture pixels.
func _px(px: float) -> float:
	return px * rect.size.x / TEX


## One pen stroke: full ink in its middle, none at its edges, so the texture needs no smoothing.
func _stroke(a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var n := (b - a).orthogonal().normalized()
	var clear := Color(col, 0.0)
	var k := _v.size()
	_v.append_array([a - n * wa, a, a + n * wa, b - n * wb, b, b + n * wb])
	_c.append_array([clear, col, clear, clear, col, clear])
	_i.append_array([k, k + 1, k + 3, k + 1, k + 4, k + 3, k + 1, k + 2, k + 4, k + 2, k + 5, k + 4])


func _line(pts: PackedVector2Array, w: float, col: Color, dash := 0.0) -> void:
	var run := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		if dash <= 0.0:
			_stroke(a, b, w, w, col)
			continue
		var l := a.distance_to(b)
		var at := 0.0
		while at < l:
			var on := fmod(run + at, dash * 1.7)
			var to := minf(l, at + ((dash - on) if on < dash else (dash * 1.7 - on)) + 0.001)
			if on < dash:
				_stroke(a.lerp(b, at / l), a.lerp(b, to / l), w, w, col)
			at = to
		run += l


## A way of even width, full colour to its edge: laid wider in ink first, it has two clean borders.
func _band(pts: PackedVector2Array, w: float, col: Color) -> void:
	var k := _v.size()
	for i in pts.size():
		var n := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).orthogonal().normalized() * w
		_v.append_array([pts[i] - n, pts[i] + n])
		_c.append_array([col, col])
		if i > 0:
			var j := k + i * 2
			_i.append_array([j - 2, j - 1, j, j - 1, j + 1, j])


func _fill(pts: PackedVector2Array, col: Color) -> void:
	var idx := Geometry2D.triangulate_polygon(pts)
	var k := _v.size()
	_v.append_array(pts)
	for _n in pts.size():
		_c.append(col)
	for i in idx:
		_i.append(k + i)


## Hachures: strokes down the fall of the ground, thicker and longer the steeper it is, thick at their head.
func _draw_hachures() -> void:
	var gap := rect.size.x / 118.0
	for j in 118:
		if _gone:
			return
		for i in 118:
			var p := rect.position + Vector2(i + 0.15 + 0.7 * _rand(i, j, 31), j + 0.15 + 0.7 * _rand(i, j, 37)) * gap
			var g := _slope(p, gap * 0.7)
			var s := g.length()
			if s < 0.2 or water_at(p) < gap * 0.5:
				continue
			var t := clampf((s - 0.2) / 0.75, 0.0, 1.0)
			var d := -g / s
			var side := d.orthogonal() * gap * 0.42
			var l := gap * lerpf(0.55, 1.25, t)
			for k: int in ([-1, 0, 1] if t > 0.3 else [0]):
				var a := p + side * k - d * l * 0.5
				if water_at(a + d * l) > 0.0:
					_stroke(a, a + d * l, _px(lerpf(1.4, 2.6, t)), _px(0.5), Color(INK, lerpf(0.3, 0.62, t)))


## Highroads: two ink edges with pale stone between. Lanes and trails: a broken line.
func _draw_roads() -> void:
	for pass_n in 2:
		for r: Dictionary in roads:
			var pts: PackedVector2Array = r["pts"]
			if int(r["rank"]) == 1:
				var w := maxf(float(r["half"]), _px(5.0))
				_band(pts, w + _px(3.5) if pass_n == 0 else w, INK if pass_n == 0 else _col["road"])
			elif pass_n == 0:
				_line(pts, _px(4.2), Color(_col["road"], 0.8))
				_line(pts, _px(3.4), INK, _px(13.0))


## The furrows of the ploughland, and the walls and hedges along the ways.
func _draw_fields(ls: ValleyLandscapeBuilder) -> void:
	if kind != "valley":
		return
	for r: Dictionary in ls.site_plan.runs:
		var hedge := String(r["type"]) == "hedge"
		if hedge:
			_line(r["pts"], _px(1.7), Color(_col["hedge"], 0.75), _px(7.0))
		else:                                             # stone by stone: a bare thin stroke among the houses reads as a line from a sign to a name
			_line(r["pts"], _px(3.0), Color(INK, 0.7), _px(3.2))


func _box(c: Vector2, half: Vector2, rot := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(c + (q * half).rotated(rot))
	return out


## `half` in the house's own frame, turned by `rot`.
func _house(c: Vector2, half: Vector2, big: bool, rot := 0.0, door := Vector2.INF) -> void:
	var round_it := Rect2(c, Vector2.ZERO)
	for q: Vector2 in _box(c, half, rot):
		round_it = round_it.expand(q)
	houses.append(round_it)
	half = half.max(Vector2.ONE * _px(5.0))
	var box := _box(c, half, rot)
	_fill(_box(c + Vector2.ONE * _px(3.5), half, rot), Color(INK, 0.35))            # its shadow, south-east as the hills'
	_fill(box, _col["roof"] if big else _col["thatch"])
	box.append(box[0])
	_line(box, _px(3.4), INK)
	var along := (Vector2(half.x, 0) if half.x >= half.y else Vector2(0, half.y)).rotated(rot)
	_stroke(c - along, c + along, _px(1.8), _px(1.8), Color(INK, 0.8))           # the ridge
	if door == Vector2.INF or rect.size.x > DOORS_M:
		return
	var at := (door - c).rotated(-rot)                # the door: a pale step in the wall it opens in
	var side := absf(at.x) * half.y > absf(at.y) * half.x
	at = Vector2(signf(at.x) * half.x, clampf(at.y, -half.y, half.y)) if side else Vector2(clampf(at.x, -half.x, half.x), signf(at.y) * half.y)
	var step := Vector2(0.45, 0.75) if side else Vector2(0.75, 0.45)
	_fill(_box(c + at.rotated(rot), step + Vector2.ONE * _px(2.4), rot), INK)
	_fill(_box(c + at.rotated(rot), step, rot), _col["road"])


## The quarters: wash, line and where their names go.
func _draw_quarters(design: RegionDesign) -> void:
	if design == null or rect.size.x > QUARTERS_M:
		return
	for rec: Dictionary in design.settlement_recs:
		var all: Array = rec.get("quarters", [])
		if all.is_empty() or not rect.grow(float(rec.get("max_reach", rec["radius"]))).has_point(rec["pos"]):
			continue
		for q: Dictionary in all:
			var edge := rounded(q["edge"])
			if edge.size() < 3:
				continue
			_fill(edge, Color(Color(String(_washes.get(String(q["kind"]), _washes[""]))), 0.26))
			var row := {"id": q["id"], "kind": q["kind"], "place": rec["hamlet_id"], "poly": edge, "name": String(q.get("name", "")) if all.size() > 1 else ""}
			if all.size() > 1:
				var ring := edge.duplicate()
				ring.append(edge[0])
				_line(ring, _px(2.6), Color(_col["quarter_ink"], 0.75), _px(9.0))
			if row["name"] != "" and _name_font != null:
				var wide := _name_font.get_string_size(row["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0
				row.merge(name_place(edge, _ways_of(rec), wide), true)
			quarters.append(row)


## What no name may lie on: the streets of the place and the roads through it, [{pts, half}].
func _ways_of(rec: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for st: Dictionary in rec.get("streets", []):
		out.append({"pts": st["points"], "half": float(st["half_width"])})
	for r: Dictionary in roads:
		if (r["box"] as Rect2).grow(float(rec["radius"])).has_point(rec["pos"]):
			out.append({"pts": r["pts"], "half": float(r["half"])})
	return out


## Corners cut twice (Chaikin): the line round plots, as a pen would go round them.
static func rounded(poly: PackedVector2Array) -> PackedVector2Array:
	var out := poly
	for _n in 2:
		var next := PackedVector2Array()
		for i in out.size():
			var a := out[i]
			var b := out[(i + 1) % out.size()]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		out = next
	return out


## Where a name lies in the quarter `edge`: the tallest writing whose box is wholly inside and touches no way, near the middle, level
## or turned with the quarter's own length. `wide`: its breadth for a height of one. {} where there is no such place. Pure.
static func name_place(edge: PackedVector2Array, ways: Array[Dictionary], wide: float) -> Dictionary:
	var box := Rect2(edge[0], Vector2.ZERO)
	var mid := Vector2.ZERO
	for p: Vector2 in edge:
		box = box.expand(p)
		mid += p / edge.size()
	var turns: Array[float] = [0.0]
	var longest := 0.0
	var own := 0.0
	for p: Vector2 in edge:
		for q: Vector2 in edge:
			if p.x < q.x and p.distance_to(q) > longest:
				longest = p.distance_to(q)
				own = (q - p).angle()
	if absf(own) > 0.05 and absf(own) < 0.9:
		turns.append(own)
	for tall: float in NAMES_M:
		var half := Vector2(tall * wide, tall * 0.72) * 0.5
		var best := {}
		var best_d := INF
		for turn: float in turns:
			var y := box.position.y
			while y <= box.end.y:
				var x := box.position.x
				while x <= box.end.x:
					var c := Vector2(x, y)
					var d := c.distance_to(mid) + absf(turn) * 6.0
					if d < best_d and _lies_free(c, half, turn, edge, ways):
						best_d = d
						best = {"at": c, "turn": turn, "font_m": tall}
					x += 2.0
				y += 2.0
		if not best.is_empty():
			return best
	return {}


static func _lies_free(c: Vector2, half: Vector2, turn: float, edge: PackedVector2Array, ways: Array[Dictionary]) -> bool:
	var corners: Array[Vector2] = []
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-0.5, -1), Vector2(0, -1), Vector2(0.5, -1), Vector2(-0.5, 1), Vector2(0, 1), Vector2(0.5, 1)]:
		var p := c + (q * half).rotated(turn)
		if not Geometry2D.is_point_in_polygon(p, edge):
			return false
		if corners.size() < 4:
			corners.append(p)
	for w: Dictionary in ways:
		var pts: PackedVector2Array = w["pts"]
		for i in pts.size() - 1:
			var a := (pts[i] - c).rotated(-turn)
			var b := (pts[i + 1] - c).rotated(-turn)
			var room := Rect2(-half, half * 2.0).grow(float(w["half"]) + 0.3)
			if room.has_point(a) or room.has_point(b) or not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), PackedVector2Array([room.position, Vector2(room.end.x, room.position.y), room.end, Vector2(room.position.x, room.end.y)])).is_empty():
				return false
	return true


func _draw_houses(ls: ValleyLandscapeBuilder, design: RegionDesign) -> void:
	var br := ValleyLandscapeBuilder.BRIDGE_CENTER
	var bl := maxf(ValleyLandscapeBuilder.BRIDGE_HALF_LEN, _px(16.0))
	for sd: float in [-1.0, 1.0]:
		var y := br.y + sd * maxf(ValleyLandscapeBuilder.BRIDGE_HALF_W, _px(7.0))
		_stroke(Vector2(br.x - bl, y), Vector2(br.x + bl, y), _px(3.4), _px(3.4), INK)
	for s: Dictionary in ls.site_plan.sites:
		if String(s["kind"]) == "structure" and not String(s["type"]).contains("bridge"):
			var half: Vector2 = s["half"]
			if String(s["type"]) == "market_cross" or half == Vector2.ZERO:
				continue
			var turn := int(s["rot"])
			var front := half.y if (turn & 1) == 0 else half.x      # (`half` is in the world's axes)
			_house(s["pos"], half * (0.9 if kind == "valley" else 1.0), String(s["type"]) != "cottage", 0.0, (s["pos"] as Vector2) + Towns.in_world(s, Vector2(0, front)))
	if design:
		for s: Dictionary in design.sites:
			for part: Variant in s.get("parts", []):
				if part is Dictionary and (part as Dictionary).get("pos") is Vector2 and (part as Dictionary).get("half") is Vector2 and ((part as Dictionary)["half"] as Vector2).x > 2.0:
					_house(part["pos"], part["half"], false)
		for rec: Dictionary in design.settlement_recs:                           # the other villages and the towns
			if not rect.grow(float(rec.get("max_reach", rec["radius"]))).has_point(rec["pos"]):
				continue
			for st: Dictionary in rec.get("streets", []):
				if not bool(st["real"]) and (st["points"] as PackedVector2Array).size() > 1:      # a real one is a road, drawn with the roads
					_band(st["points"], maxf(float(st["half_width"]), _px(1.6)), _col["road"])
					streets.append({"pts": st["points"], "half": float(st["half_width"])})
			for b: Dictionary in rec.get("buildings", []):
				var own := Towns.own_half(b)
				_house(b["pos"], own, String(b["type"]) != "cottage", Towns.in_world(b, Vector2.RIGHT).angle(), b.get("door", Vector2.INF))


## Woods: single trees, drawn from the north down so that the nearer stands before the farther.
func _draw_trees() -> void:
	var gap := maxf(rect.size.x / 62.0, TREES_M)
	var across := ceili(rect.size.x / gap)
	var ls := _ls
	var design := _design
	for j in across:
		if _gone:
			return
		for i in across:
			var p := rect.position + Vector2(i + 0.5 + 0.8 * (_rand(i, j, 5) - 0.5) + 0.5 * (j % 2), j + 0.5 + 0.7 * (_rand(i, j, 9) - 0.5)) * gap
			if not rect.grow(-gap * 0.6).has_point(p):
				continue
			var w := _at(_wood, p)
			if _rand(i, j, 13) > w * 1.15 - 0.06 or water_at(p) < gap * 0.45 or _near_way(p, gap * 0.42):
				continue
			var b: Dictionary = design.sample_biome(p.x, p.y) if design else ls.sample_biome(p.x, p.y)
			_tree(p, gap * lerpf(0.36, 0.52, _rand(i, j, 17)), String(b["tree_species"]) in ["pine", "spruce"])


func _near_way(p: Vector2, d: float) -> bool:
	for r: Dictionary in roads:
		if not (r["box"] as Rect2).grow(d + float(r["half"])).has_point(p):
			continue
		var pts: PackedVector2Array = r["pts"]
		for k in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1]).distance_to(p) < d + float(r["half"]):
				return true
	for h: Rect2 in houses:
		if h.grow(d).has_point(p):
			return true
	return false


func _tree(p: Vector2, r: float, fir: bool) -> void:
	var out := PackedVector2Array()
	var green := _col["leaf"]
	_stroke(p + Vector2(-r * 0.7, r * 0.12), p + Vector2(r * 1.2, r * 0.12), r * 0.16, r * 0.05, Color(INK, 0.35))      # its shadow on the ground
	if fir:
		out = PackedVector2Array([p + Vector2(-r * 0.62, 0), p + Vector2(0, -r * 2.1), p + Vector2(r * 0.62, 0)])
		_fill(out, green.darkened(0.16))
		_fill(PackedVector2Array([out[1], out[2], p + Vector2(r * 0.12, 0)]), Color(INK, 0.32))
	else:
		_stroke(p, p + Vector2(0, -r * 0.6), _px(2.2), _px(1.8), INK)
		for k in 9:
			var a := TAU * k / 9.0
			out.append(p + Vector2(cos(a) * r * 0.86, -r * 1.15 + sin(a) * r * 0.74) * 1.0)
		_fill(out, green)
		_fill(PackedVector2Array([out[8], out[0], out[1], out[2], out[3]]), Color(INK, 0.26))
	out.append(out[0])
	_line(out, _px(2.5), INK)


# ------------------------------------------------------------------ the main thread

func _poll() -> void:
	_gone = not is_instance_valid(_world) or _world.landscape != _ls       # a load keeps the world's node and gives it another valley
	if _samples >= 0:
		if not WorkerThreadPool.is_group_task_completed(_samples):
			return
		WorkerThreadPool.wait_for_group_task_completion(_samples)
		_samples = -1
		if not _gone:
			_task = WorkerThreadPool.add_task(_read, false, "the map's ground")  # l10n: ok (the worker task's name in the debugger)
			return
	if _gone:                                          # the world went while its ground was read
		if _task < 0 or WorkerThreadPool.is_task_completed(_task):
			if _task >= 0:
				WorkerThreadPool.wait_for_task_completion(_task)
				_task = -1
			_forget()
			let_go()
			(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_poll)
		return
	if not _world.is_inside_tree():
		return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if DisplayServer.get_name() == "headless":
			_world.get_tree().process_frame.disconnect(_poll)
			_forget()
			ready = true
			drawn.emit()
			return
		var t0 := Time.get_ticks_usec()
		_hand_over()
		hand_ms = (Time.get_ticks_usec() - t0) / 1000.0
		return
	_world.get_tree().process_frame.disconnect(_poll)
	texture = _vp.get_texture()
	_forget()
	ready = true
	drawn.emit()


func _forget() -> void:
	_v.clear()
	_c.clear()
	_i.clear()
	_bands.clear()
	_wood.clear()
	_field.clear()
	_mask.clear()
	_relief.clear()
	_ls = null
	_design = null
	_world = null
	if _root_hooked != null and is_instance_valid(_root_hooked) and _root_hooked.tree_exiting.is_connected(_end):
		_root_hooked.tree_exiting.disconnect(_end)
	_root_hooked = null


func _hand_over() -> void:
	_vp = SubViewport.new()
	_vp.name = "ChartSheet_" + kind.replace(":", "_")
	_vp.size = Vector2i(TEX, TEX)
	_vp.disable_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var paper := ColorRect.new()
	paper.size = Vector2(TEX, TEX)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, _relief)))
	mat.set_shader_parameter("mask", ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGB8, _mask)))
	mat.set_shader_parameter("span_m", rect.size.x)
	mat.set_shader_parameter("reach_m", _reach())
	paper.material = mat
	_vp.add_child(paper)
	var named := quarters.filter(func(q: Dictionary) -> bool: return q.has("at"))
	if named.is_empty():
		_vp.add_child(_pen_of(_i))
	else:
		_vp.add_child(_pen_of(_i.slice(0, _split)))
		var writer := Node2D.new()
		writer.draw.connect(_write_quarters.bind(writer, named, _name_font, _col["quarter_ink"]))
		_vp.add_child(writer)
		_vp.add_child(_pen_of(_i.slice(_split)))
	_world.add_child(_vp)


func _pen_of(idx: PackedInt32Array) -> MeshInstance2D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var pen := MeshInstance2D.new()
	pen.mesh = mesh
	pen.scale = Vector2.ONE * (TEX / rect.size.x)
	pen.position = -rect.position * pen.scale
	return pen


## Large and pale, under the houses.
func _write_quarters(on: Node2D, named: Array, font: Font, col: Color) -> void:
	var k := TEX / rect.size.x
	for q: Dictionary in named:
		var px := int(roundf(float(q["font_m"]) * k))
		var ts := font.get_string_size(q["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		on.draw_set_transform(((q["at"] as Vector2) - rect.position) * k, float(q["turn"]), Vector2.ONE)
		on.draw_string(font, Vector2(-ts.x * 0.5, px * 0.3), q["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(col, 0.62))
	on.draw_set_transform(Vector2.ZERO)
