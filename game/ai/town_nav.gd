class_name TownNav
extends RefCounted
## Walking routes for town and road people on the valley heightfield (AI spec 1.2: the valley has no VoxelNav, so
## agents steer over the ground between anchors). Obstacles are the oriented collision boxes the town builder already
## made for its buildings, stalls and well, read at run time, so a route follows whatever the World track builds.
## A route is a short visibility-graph path round the corners of those boxes.

const INFLATE_M := 0.55        # keep a body's half width off every wall
const CORNER_M := 0.95         # route corners stand this far out from a box corner
const MAX_BOX_HALF_M := 40.0
const MAX_NODES_EXPANDED := 400

var boxes: Array[Dictionary] = []     # {c: Vector2, hx, hz, ax: Vector2 (local +x in world), az: Vector2}
var _corners: PackedVector2Array = PackedVector2Array()
## The route corners that stand in the open (the A* nodes after start and goal), and whether each pair of them sees
## the other (0 not asked yet, 1 clear, 2 blocked). Boxes do not move, so a pair is tested once for the whole run
## instead of once per route: a walk-to-work route used to cost a few ms of segment tests, enough for a frame
## spike when several people set out on the same minute (round three). Any new box clears both.
var _open: PackedVector2Array = PackedVector2Array()
var _open_ok := false
## Per box, its world-space bounds at INFLATE_M (min x, min z, max x, max z) with a millimetre to spare: is_clear
## skips a box whose bounds a segment's bounds do not touch, before the exact oriented test (same answers, fewer tests).
var _bb: PackedFloat32Array = PackedFloat32Array()
const BB_SPARE_M := 0.001
var _vis: PackedByteArray = PackedByteArray()
var _warm_i := 0
## Which boxes reach into which square of the town, for box_index_at.
const GRID_M := 4.0
const GRID_SPARE_M := 1.0
var _grid: Dictionary = {}
var _grid_ok := false
var _own := -1                 # how many boxes are the town's own; those after them are props (set_props)


## Reads every box collision shape under `body` (the town's static architecture body).
func build_from_body(body: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = build_from_body_q29(body)
	ValleyLife.QE("town_nav.build_from_body", _qt)
	return _qr


func build_from_body_q29(body: Node) -> int:
	boxes.clear()
	_own = -1
	_corners.clear()
	_bb.clear()
	_open_ok = false
	_grid_ok = false
	if body == null or not is_instance_valid(body):
		return 0
	for c: Node in body.get_children():
		var cs := c as CollisionShape3D
		if cs == null or cs.disabled or not (cs.shape is BoxShape3D):
			continue
		var sz := (cs.shape as BoxShape3D).size
		var xf := cs.global_transform if cs.is_inside_tree() else cs.transform
		add_box(Vector2(xf.origin.x, xf.origin.z), sz.x * 0.5, sz.z * 0.5,
			Vector2(xf.basis.x.x, xf.basis.x.z), Vector2(xf.basis.z.x, xf.basis.z.z))
	return boxes.size()


func add_box(center: Vector2, hx: float, hz: float, axis_x: Vector2, axis_z: Vector2) -> void:
	var _qt := ValleyLife.QB()
	add_box_q29(center, hx, hz, axis_x, axis_z)
	ValleyLife.QE("town_nav.add_box", _qt)


func add_box_q29(center: Vector2, hx: float, hz: float, axis_x: Vector2, axis_z: Vector2) -> void:
	if hx > MAX_BOX_HALF_M or hz > MAX_BOX_HALF_M or hx <= 0.01 or hz <= 0.01:
		return
	var ax := axis_x.normalized() if axis_x.length_squared() > 1e-6 else Vector2(1, 0)
	var az := axis_z.normalized() if axis_z.length_squared() > 1e-6 else Vector2(0, 1)
	boxes.append({"c": center, "hx": hx, "hz": hz, "ax": ax, "az": az})
	_open_ok = false
	_grid_ok = false
	var ex := absf(ax.x) * (hx + INFLATE_M) + absf(az.x) * (hz + INFLATE_M) + BB_SPARE_M
	var ez := absf(ax.y) * (hx + INFLATE_M) + absf(az.y) * (hz + INFLATE_M) + BB_SPARE_M
	_bb.append_array(PackedFloat32Array([center.x - ex, center.y - ez, center.x + ex, center.y + ez]))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_corners.append(center + ax * sx * (hx + CORNER_M) + az * sz * (hz + CORNER_M))


func add_circle(center: Vector2, radius: float) -> void:
	var _qt := ValleyLife.QB()
	add_circle_q29(center, radius)
	ValleyLife.QE("town_nav.add_circle", _qt)


func add_circle_q29(center: Vector2, radius: float) -> void:
	add_box(center, radius, radius, Vector2(1, 0), Vector2(0, 1))


## The things that stand about besides the houses (WalkRound), each [centre, half x, half z, axis x, axis z], in place of
## those given before. They are taken by place and not in the order they were put up, so that a way is the same in every session.
func set_props(props: Array) -> void:
	var _qt := ValleyLife.QB()
	set_props_q29(props)
	ValleyLife.QE("town_nav.set_props", _qt)


func set_props_q29(props: Array) -> void:
	if _own < 0:
		_own = boxes.size()
	boxes.resize(_own)
	_bb.resize(_own * 4)
	_corners.resize(_own * 4)
	_open_ok = false
	_grid_ok = false
	var by_place := props.duplicate()
	by_place.sort_custom(func(a: Array, b: Array) -> bool: return a < b)
	for p: Array in by_place:
		add_box(p[0], p[1], p[2], p[3], p[4])


## Whether every pair of corners has been asked (a prop put up asks for them again).
func is_warm() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_warm_q29()
	ValleyLife.QE("town_nav.is_warm", _qt)
	return _qr


func is_warm_q29() -> bool:
	return _open_ok and _warm_i >= _vis.size()


static func _local(b: Dictionary, p: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _local_q29(b, p)
	ValleyLife.QE("town_nav._local", _qt)
	return _qr


static func _local_q29(b: Dictionary, p: Vector2) -> Vector2:
	var d := p - (b["c"] as Vector2)
	return Vector2(d.dot(b["ax"] as Vector2), d.dot(b["az"] as Vector2))


func box_index_at(p: Vector2, inflate: float = INFLATE_M) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = box_index_at_q29(p, inflate)
	ValleyLife.QE("town_nav.box_index_at", _qt)
	return _qr


func box_index_at_q29(p: Vector2, inflate: float = INFLATE_M) -> int:
	if inflate <= GRID_SPARE_M:
		if not _grid_ok:
			_make_grid()
		var at: Variant = _grid.get(Vector2i(floori(p.x / GRID_M), floori(p.y / GRID_M)))
		if at == null:
			return -1                       # nothing stands near: most places, and it is asked for every walker every tick
		for i: int in at as PackedInt32Array:
			var b: Dictionary = boxes[i]
			var l := _local(b, p)
			if absf(l.x) < float(b["hx"]) + inflate and absf(l.y) < float(b["hz"]) + inflate:
				return i
		return -1
	for i in boxes.size():
		var b: Dictionary = boxes[i]
		var l := _local(b, p)
		if absf(l.x) < float(b["hx"]) + inflate and absf(l.y) < float(b["hz"]) + inflate:
			return i
	return -1


func _make_grid() -> void:
	var _qt := ValleyLife.QB()
	_make_grid_q29()
	ValleyLife.QE("town_nav._make_grid", _qt)


func _make_grid_q29() -> void:
	_grid.clear()
	for i in boxes.size():
		var b: Dictionary = boxes[i]
		var c: Vector2 = b["c"]
		var ax: Vector2 = b["ax"]
		var az: Vector2 = b["az"]
		var hx := float(b["hx"]) + GRID_SPARE_M
		var hz := float(b["hz"]) + GRID_SPARE_M
		var e := Vector2(absf(ax.x) * hx + absf(az.x) * hz, absf(ax.y) * hx + absf(az.y) * hz)
		for gx in range(floori((c.x - e.x) / GRID_M), floori((c.x + e.x) / GRID_M) + 1):
			for gz in range(floori((c.y - e.y) / GRID_M), floori((c.y + e.y) / GRID_M) + 1):
				var k := Vector2i(gx, gz)
				var l: PackedInt32Array = _grid.get(k, PackedInt32Array())
				l.append(i)
				_grid[k] = l
	_grid_ok = true


## The nearest point just outside box `i` from `p` (the side a body would step out through).
func exit_point(i: int, p: Vector2) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = exit_point_q29(i, p)
	ValleyLife.QE("town_nav.exit_point", _qt)
	return _qr


func exit_point_q29(i: int, p: Vector2) -> Vector2:
	var b: Dictionary = boxes[i]
	var l := _local(b, p)
	var ex := float(b["hx"]) + CORNER_M
	var ez := float(b["hz"]) + CORNER_M
	var dx := ex - absf(l.x)
	var dz := ez - absf(l.y)
	if dx < dz:
		l.x = ex * (1.0 if l.x >= 0.0 else -1.0)
	else:
		l.y = ez * (1.0 if l.y >= 0.0 else -1.0)
	return (b["c"] as Vector2) + (b["ax"] as Vector2) * l.x + (b["az"] as Vector2) * l.y


static func _seg_hits_box(b: Dictionary, a: Vector2, c: Vector2, inflate: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _seg_hits_box_q29(b, a, c, inflate)
	ValleyLife.QE("town_nav._seg_hits_box", _qt)
	return _qr


static func _seg_hits_box_q29(b: Dictionary, a: Vector2, c: Vector2, inflate: float) -> bool:
	var la := _local(b, a)
	var lc := _local(b, c)
	var hx := float(b["hx"]) + inflate
	var hz := float(b["hz"]) + inflate
	var d := lc - la
	var t0 := 0.0
	var t1 := 1.0
	for axis in 2:
		var o := la.x if axis == 0 else la.y
		var dd := d.x if axis == 0 else d.y
		var h := hx if axis == 0 else hz
		if absf(dd) < 1e-7:
			if absf(o) >= h:
				return false
		else:
			var ta := (-h - o) / dd
			var tb := (h - o) / dd
			if ta > tb:
				var tmp := ta
				ta = tb
				tb = tmp
			t0 = maxf(t0, ta)
			t1 = minf(t1, tb)
			if t0 >= t1:
				return false
	return true


func is_clear(a: Vector2, c: Vector2, ignore_a: int = -1, ignore_b: int = -1) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_clear_q29(a, c, ignore_a, ignore_b)
	ValleyLife.QE("town_nav.is_clear", _qt)
	return _qr


func is_clear_q29(a: Vector2, c: Vector2, ignore_a: int = -1, ignore_b: int = -1) -> bool:
	var x0 := minf(a.x, c.x)
	var x1 := maxf(a.x, c.x)
	var z0 := minf(a.y, c.y)
	var z1 := maxf(a.y, c.y)
	for i in boxes.size():
		if i == ignore_a or i == ignore_b:
			continue
		var k := i * 4
		if _bb[k] > x1 or _bb[k + 2] < x0 or _bb[k + 1] > z1 or _bb[k + 3] < z0:
			continue
		if _seg_hits_box(boxes[i], a, c, INFLATE_M):
			return false
	return true


## Waypoints from `from` to `to` (the last one is `to`). Always returns at least [to]: if no route is found the walker
## goes straight, which is what the valley did before. Bent round what a player built or dug (lane DG, HandBars).
func find_path(from: Vector2, to: Vector2, hands := true) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = find_path_q29(from, to, hands)
	ValleyLife.QE("town_nav.find_path", _qt)
	return _qr


func find_path_q29(from: Vector2, to: Vector2, hands := true) -> PackedVector2Array:
	return HandBars.bend(plain_path(from, to), from, hands)


## The same without the player's walls: for whoever hands it to a PathWalk, which goes round them itself and asks again
## when one comes down (it must know where the way was going before it was bent).
func plain_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = plain_path_q29(from, to)
	ValleyLife.QE("town_nav.plain_path", _qt)
	return _qr


func plain_path_q29(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var start := from
	var goal := to
	var pre := PackedVector2Array()
	var post := PackedVector2Array()
	var bi := box_index_at(from)
	if bi >= 0:
		start = exit_point(bi, from)
		pre.append(start)
	var gi := box_index_at(to)
	if gi >= 0:
		goal = exit_point(gi, to)
		post.append(to)
	if is_clear(start, goal):
		out.append_array(pre)
		out.append(goal)
		out.append_array(post)
		return _dedupe(out)

	# A* over the box corners that are themselves in the open. Whether two corners see each other is asked only when the way
	# over the second is the shortest left: until then the leg is taken as open, and one that proves shut gives way to the next
	# best (_next_best). So the same corners are visited in the same order as if every leg had been tried first, and of the tens
	# of thousands of legs of a big town (300 ms and more in one frame) some hundreds are.
	_open_corners()
	var m := _open.size()
	var nodes := PackedVector2Array([start, goal])
	nodes.append_array(_open)
	var n := nodes.size()
	var g := PackedFloat32Array()
	g.resize(n)
	g.fill(INF)
	var came := PackedInt32Array()
	came.resize(n)
	came.fill(-1)
	var closed := PackedByteArray()
	closed.resize(n)
	var shut := PackedByteArray()           # legs from the start (by corner), then legs to the goal: 1 clear, 2 not
	shut.resize(n * 2)
	g[0] = 0.0
	var open: Array[int] = [0]
	var done := PackedInt32Array()          # the corners visited, in their order
	var found := false
	while not open.is_empty() and done.size() < MAX_NODES_EXPANDED:
		var best_k := 0
		var best_f := INF
		for k in open.size():
			var idx := open[k]
			var fcost := g[idx] + nodes[idx].distance_to(goal)
			if fcost < best_f:
				best_f = fcost
				best_k = k
		var cur := open[best_k]
		if cur != 0 and not _leg(came[cur], cur, nodes, shut, m):
			_next_best(cur, done, nodes, g, came, shut, m)
			if came[cur] < 0:
				open.remove_at(best_k)      # nobody visited so far sees it; one visited later may
			continue
		open.remove_at(best_k)
		if cur == 1:
			found = true
			break
		closed[cur] = 1
		done.append(cur)
		var on: Variant = _sees(cur - 2) if cur >= 2 and is_warm() else n       # the corners it sees, else every one, in the same order
		var from_cur := nodes[cur]
		var g_cur := g[cur]
		for j: int in on:
			if closed[j] == 1 or j == cur:
				continue
			var ng := g_cur + from_cur.distance_to(nodes[j])
			if ng >= g[j]:
				continue
			if cur >= 2 and j >= 2 and _vis[(cur - 2) * m + (j - 2)] == 2:
				continue
			if is_inf(g[j]):
				open.append(j)          # once: it is weighed by its g as it is when looked at, and a second entry was only ever passed over
			g[j] = ng
			came[j] = cur
	out.append_array(pre)
	if found:
		var chain: Array[int] = []
		var at := 1
		while at > 0:
			chain.append(at)
			at = came[at]
		chain.reverse()
		for idx: int in chain:
			out.append(nodes[idx])
	else:
		out.append(goal)
	out.append_array(post)
	return _dedupe(out)


## Whether the leg from node `a` to node `b` of plain_path is clear, asked once.
func _leg(a: int, b: int, nodes: PackedVector2Array, shut: PackedByteArray, m: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _leg_q29(a, b, nodes, shut, m)
	ValleyLife.QE("town_nav._leg", _qt)
	return _qr


func _leg_q29(a: int, b: int, nodes: PackedVector2Array, shut: PackedByteArray, m: int) -> bool:
	if a >= 2 and b >= 2:
		var vi := (a - 2) * m + (b - 2)
		if _vis[vi] == 0:
			_vis[vi] = 1 if is_clear(nodes[a], nodes[b]) else 2      # one way: a to b, and never the other
		return _vis[vi] == 1
	var k := b if a == 0 else nodes.size() + a
	if shut[k] == 0:
		shut[k] = 1 if is_clear(nodes[a], nodes[b]) else 2
	return shut[k] == 1


## The shortest way to node `j` over the visited ones whose leg to it is not known to be shut; came[j] = -1 without one.
func _next_best(j: int, done: PackedInt32Array, nodes: PackedVector2Array, g: PackedFloat32Array, came: PackedInt32Array, shut: PackedByteArray, m: int) -> void:
	var _qt := ValleyLife.QB()
	_next_best_q29(j, done, nodes, g, came, shut, m)
	ValleyLife.QE("town_nav._next_best", _qt)


func _next_best_q29(j: int, done: PackedInt32Array, nodes: PackedVector2Array, g: PackedFloat32Array, came: PackedInt32Array, shut: PackedByteArray, m: int) -> void:
	var best := INF
	var who := -1
	var n := nodes.size()
	for c: int in done:
		var d := g[c] + nodes[c].distance_to(nodes[j])
		if d >= best:
			continue
		if (_vis[(c - 2) * m + (j - 2)] if c >= 2 and j >= 2 else shut[j if c == 0 else n + c]) == 2:
			continue
		best = d
		who = c
	g[j] = best
	came[j] = who


var _seen_from := {}                     # corner -> the nodes of find_path worth a look from it: the goal, and the corners in its sight


func _sees(i: int) -> PackedInt32Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedInt32Array = _sees_q29(i)
	ValleyLife.QE("town_nav._sees", _qt)
	return _qr


func _sees_q29(i: int) -> PackedInt32Array:
	if not _seen_from.has(i):
		var m := _open.size()
		var out := PackedInt32Array([0, 1])
		for k in m:
			if _vis[i * m + k] == 1:
				out.append(k + 2)
		_seen_from[i] = out
	return _seen_from[i]


## Asks the pairs of corners nobody has asked yet, for about `budget_us`. Called every frame until it says false: the
## first routes of a journey used to ask thousands of them in one frame (100 ms and more, the whole picture stood).
func warm(budget_us: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = warm_q29(budget_us)
	ValleyLife.QE("town_nav.warm", _qt)
	return _qr


func warm_q29(budget_us: int) -> bool:
	_open_corners()
	var m := _open.size()
	var till := Time.get_ticks_usec() + budget_us
	while _warm_i < _vis.size():
		if _vis[_warm_i] == 0:
			_vis[_warm_i] = 1 if is_clear(_open[_warm_i / m], _open[_warm_i % m]) else 2
			if Time.get_ticks_usec() > till:
				return true
		_warm_i += 1
	return false


func _open_corners() -> void:
	var _qt := ValleyLife.QB()
	_open_corners_q29()
	ValleyLife.QE("town_nav._open_corners", _qt)


func _open_corners_q29() -> void:
	if _open_ok:
		return
	_open = PackedVector2Array()
	for c: Vector2 in _corners:
		if box_index_at(c) < 0:
			_open.append(c)
	_vis = PackedByteArray()
	_vis.resize(_open.size() * _open.size())
	_open_ok = true
	_warm_i = 0
	_seen_from.clear()


static func _dedupe(pts: PackedVector2Array) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _dedupe_q29(pts)
	ValleyLife.QE("town_nav._dedupe", _qt)
	return _qr


static func _dedupe_q29(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		if out.is_empty() or out[out.size() - 1].distance_to(p) > 0.05:
			out.append(p)
	return out


static func path_length(from: Vector2, pts: PackedVector2Array) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = path_length_q29(from, pts)
	ValleyLife.QE("town_nav.path_length", _qt)
	return _qr


static func path_length_q29(from: Vector2, pts: PackedVector2Array) -> float:
	var total := 0.0
	var prev := from
	for p: Vector2 in pts:
		total += prev.distance_to(p)
		prev = p
	return total
