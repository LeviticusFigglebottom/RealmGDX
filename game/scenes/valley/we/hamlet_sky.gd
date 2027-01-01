class_name HamletSky
extends Node3D
## Cloud WE: how a hamlet's houses and yards answer the sky (docs/cloud/we/hamlet_sky.md), Belorgard's and the country's alike.
## WeWeatherLife owns one and tells it what the weather asks (WeatherActs.shelter: the one source).
##   WASHING   the lines are drawn without what hangs on them; that is a mesh of its own beside them (split_washing, on the
##             worker that merges the craft), taken in while anything falls or it blows hard, and hung out again after.
##   SHUTTERS  in hard weather boards are swung to over the windows (windows_of finds them in a house's own panes), each at its
##             own moment; one MultiMesh a site, made when it is first wanted and let go when the last one is open.
##   BYRES     a roof on four posts in the pens of the larger beasts (plan_byre, byre_mesh); YardAnimals sends them under it.
## The state hangs on the sky alone: nothing is saved, and what comes into view in a storm stands as the storm has it.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const GROUP := &"we_hamlet"             # nodes with a "Washing" mesh or windows
const WINDOWS := &"we_windows"           # their meta: [centre, out, width, height] each
const SITE := &"we_site"                 # their meta: a building of Belorgard, by its index among the dressing's sites
const WASHING := "Washing"      # l10n: ok (the name of a node, never shown)
const LINE := "washing_line"
const VOX := 1.0 / 16.0
const LOOK_S := 0.5
const LEAST_M := 0.3                     # panes smaller than this are a lamp's, larger than MOST_M a shop front's
const MOST_M := 2.4
const JOIN_M := 0.14                     # so near, two panes are one window

static var _mutex := Mutex.new()
static var _win := {}                    # prefab key -> its windows, in its own space
static var _byres := {}                  # "w x d" -> its surfaces

var asks: StringName = &""
var _rows := {}                          # instance id -> {node, wash, wt, wd, boards, wins, bt, delays, span}
var _t := LOOK_S
var _leaf: ArrayMesh = null
var _moving := false


static func rules() -> Dictionary:
	return WeatherActs.rules().get("hamlet_sky", {})


# ------------------------------------------------------------------ on the worker that merges a town's craft

## The surfaces of a grown washing line in two: [the props, the rope and the basket, what hangs on it]. Read off where its
## triangles lie: the cloths are one voxel thick, between the props and under the rope.
static func split_washing(arrays: Array) -> Array:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var stay := PackedInt32Array()
	var hung := PackedInt32Array()
	for t in range(0, ix.size() - 2, 3):
		var cloth := true
		for k in 3:
			var p := v[ix[t + k]] / VOX
			var u := (p.x + 0.5) / 50.0
			cloth = cloth and absf(p.x) < 46.0 and absf(p.z) < 0.6 and p.y > 6.0 and p.y < 31.6 - 4.0 * (1.0 - u * u)
		for k in 3:
			if cloth:
				hung.append(ix[t + k])
			else:
				stay.append(ix[t + k])
	return [_only(arrays, stay), _only(arrays, hung)]


## `arrays` with the corners of these triangles only.
static func _only(arrays: Array, ix: PackedInt32Array) -> Array:
	if ix.is_empty():
		return []
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var to := {}
	var from := PackedInt32Array()
	var idx := PackedInt32Array()
	for i in ix:
		if not to.has(i):
			to[i] = from.size()
			from.append(i)
		idx.append(int(to[i]))
	var v0: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n0: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var c0: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var a0: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var b0: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2] if typeof(arrays[Mesh.ARRAY_TEX_UV2]) != TYPE_NIL else PackedVector2Array()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for i in from:
		v.append(v0[i])
		n.append(n0[i])
		c.append(c0[i])
		a.append(a0[i])
		if not b0.is_empty():
			b.append(b0[i])
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_COLOR] = c
	out[Mesh.ARRAY_TEX_UV] = a
	if not b.is_empty():
		out[Mesh.ARRAY_TEX_UV2] = b
	out[Mesh.ARRAY_INDEX] = idx
	return out


## The windows of a house from its surfaces ([[arrays, glows], ..]).
static func learn(key: String, surfaces: Array) -> Array:
	_mutex.lock()
	var had: Variant = _win.get(key)
	_mutex.unlock()
	if had is Array:
		return had
	var glow: Array = []
	for sf: Array in surfaces:
		if bool(sf[1]):
			glow.append(sf[0])
	return windows_of(key, glow)


## The windows of a house, read off its own lit panes and kept by its prefab `key`: [centre, out, width, height] each, in its own space.
static func windows_of(key: String, glow: Array) -> Array:
	_mutex.lock()
	var had: Variant = _win.get(key)
	_mutex.unlock()
	if had is Array:
		return had
	var out := _read_windows(glow)
	_mutex.lock()
	_win[key] = out
	_mutex.unlock()
	return out


static func _read_windows(glow: Array) -> Array:
	var planes := {}                     # way and depth -> [Rect2 across and up]
	var way := {}
	for a: Array in glow:
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, ix.size() - 2, 3):
			var n: Vector3 = nn[ix[t]]
			if absf(n.y) > 0.1:
				continue
			var side := Vector3(-n.z, 0.0, n.x)
			var depth := v[ix[t]].dot(n)
			if depth < 0.0:
				continue                 # the pane's other side: it looks into the room
			var box := Rect2(Vector2(v[ix[t]].dot(side), v[ix[t]].y), Vector2.ZERO)
			box = box.expand(Vector2(v[ix[t + 1]].dot(side), v[ix[t + 1]].y)).expand(Vector2(v[ix[t + 2]].dot(side), v[ix[t + 2]].y))
			var k := Vector3i(roundi(n.x * 100.0), roundi(n.z * 100.0), roundi(depth * 32.0))
			if not planes.has(k):
				planes[k] = []
				way[k] = [n, depth]
			(planes[k] as Array).append(box)
	var found: Array = []                # [n, depth, Rect2]
	for k: Vector3i in planes:
		var boxes: Array = planes[k]
		var grew := true
		while grew:
			grew = false
			for i in range(boxes.size() - 1, 0, -1):
				for j in i:
					if (boxes[j] as Rect2).grow(JOIN_M).intersects(boxes[i] as Rect2, true):
						boxes[j] = (boxes[j] as Rect2).merge(boxes[i] as Rect2)
						boxes.remove_at(i)
						grew = true
						break
		for bx: Rect2 in boxes:
			found.append([way[k][0], way[k][1], bx])
	# Panes set at two depths in one frame are one window: the outer one.
	found.sort_custom(func(p: Array, q: Array) -> bool: return float(p[1]) > float(q[1]))
	var out: Array = []
	var kept: Array = []
	for f: Array in found:
		var bx: Rect2 = f[2]
		if bx.size.x < LEAST_M or bx.size.y < LEAST_M or bx.size.x > MOST_M or bx.size.y > MOST_M or bx.get_center().y < 0.7:
			continue
		var twice := false
		for q: Array in kept:
			twice = twice or (q[0] as Vector3).dot(f[0]) > 0.99 and float(q[1]) - float(f[1]) < 0.4 and (q[2] as Rect2).intersects(bx)
		if twice:
			continue
		kept.append(f)
		var n: Vector3 = f[0]
		var side := Vector3(-n.z, 0.0, n.x)
		out.append([side * bx.get_center().x + Vector3.UP * bx.get_center().y + n * float(f[1]), n, bx.size.x, bx.size.y])
	return out


## The same windows where the house stands.
static func set_at(wins: Array, xf: Transform3D, into: Array) -> void:
	for w: Array in wins:
		into.append([xf * (w[0] as Vector3), (xf.basis * (w[1] as Vector3)).normalized(), w[2], w[3]])


## A node (not yet in the tree) that has washing or windows is known to the sky from here on.
static func mark(node: Node, wins: Array) -> void:
	node.set_meta(WINDOWS, wins)
	node.add_to_group(GROUP)


# ------------------------------------------------------------------ the turn of the weather (main thread)

## What the weather asks now. `at_once`: it has been so for long.
func turn(p_asks: StringName, at_once := false) -> void:
	asks = p_asks
	_moving = true
	if at_once:
		_look()
		for r: Dictionary in _rows.values():
			_put(r, true)


func washing_in() -> bool:
	return asks != &""


func shut() -> bool:
	return asks == &"hard"


func tick(dt: float) -> void:
	_t += dt
	if _t >= LOOK_S:
		_t = 0.0
		_look()
	if not _moving:
		return
	_moving = false
	for r: Dictionary in _rows.values():
		var wt := float(r["wt"])
		var bt := float(r["bt"])
		r["wt"] = clampf(wt + (dt if washing_in() else -dt), 0.0, float(r["wd"]) + float(rules().get("washing_s", 1.2)))
		r["bt"] = clampf(bt + (dt if shut() else -dt), 0.0, float(r["span"]))
		if r["wt"] != wt or r["bt"] != bt:
			_moving = true
			_show(r, r["wt"] != wt, r["bt"] != bt)


## Sites come and go with the player's way: a new one stands as the weather has it.
func _look() -> void:
	if not is_inside_tree():
		return
	for id: int in _rows.keys():
		if not is_instance_valid(instance_from_id(id)):
			_rows.erase(id)
	for n: Node in get_tree().get_nodes_in_group(GROUP):
		if _rows.has(n.get_instance_id()):
			continue
		var h := absi(hash(String(n.name)))
		var spread := float(rules().get("spread_s", 40.0))
		var wins: Array = (n.get_meta(WINDOWS, []) as Array)
		var share := float(rules().get("shutter_share", 0.9))
		var used: Array = []
		var delays := PackedFloat32Array()
		for i in wins.size():
			if VoxelVolume.hash3(i, h & 0xFFFF, 17) <= share:
				used.append(wins[i])
				delays.append(VoxelVolume.hash3(i, h & 0xFFFF, 29) * spread)
		var r := {"node": n, "wash": n.get_node_or_null(NodePath(WASHING)), "wt": 0.0, "wd": float(h % 100) / 100.0 * spread * 0.5, "boards": null,
			"wins": used, "bt": 0.0, "at": PackedFloat32Array(), "delays": delays, "span": (spread + float(rules().get("swing_s", 0.8))) if not used.is_empty() else 0.0}
		_rows[n.get_instance_id()] = r
		_put(r, true)


func _put(r: Dictionary, _at_once: bool) -> void:
	r["wt"] = (float(r["wd"]) + float(rules().get("washing_s", 1.2))) if washing_in() else 0.0
	r["bt"] = float(r["span"]) if shut() else 0.0
	_show(r, true, true)


func _show(r: Dictionary, wash: bool, boards: bool) -> void:
	var mi := r["wash"] as GeometryInstance3D if is_instance_valid(r["wash"]) else null
	if wash and mi != null:
		var gone := clampf((float(r["wt"]) - float(r["wd"])) / float(rules().get("washing_s", 1.2)), 0.0, 1.0)
		mi.transparency = gone
		mi.visible = gone < 0.999
	if not boards or (r["wins"] as Array).is_empty():
		return
	var mm := r["boards"] as MultiMeshInstance3D if is_instance_valid(r["boards"]) else null
	if float(r["bt"]) <= 0.0 or _changed(r["node"] as Node):
		if mm != null:
			mm.queue_free()
		r["boards"] = null
		return
	if mm == null:
		mm = _hang(r)
		r["boards"] = mm
	var swing := float(rules().get("swing_s", 0.8))
	var delays: PackedFloat32Array = r["delays"]
	var at: PackedFloat32Array = r["at"]
	for i in delays.size():
		var to := clampf((float(r["bt"]) - delays[i]) / swing, 0.0, 1.0)
		if at[i] == to:
			continue
		at[i] = to
		for leaf in 2:
			mm.multimesh.set_instance_transform(i * 2 + leaf, leaf_at(r["wins"][i], leaf, to))
	r["at"] = at


## Whether the house of Belorgard this node stands for is drawn by something else now (burnt, rebuilt: CraftCellPatch).
func _changed(n: Node) -> bool:
	if not n.has_meta(SITE):
		return false
	var ow: Variant = _overworld()
	var d: Variant = (ow as Object).get(&"dress") if ow != null else null
	return d is Dictionary and ((d as Dictionary).get("overrides", {}) as Dictionary).has(int(n.get_meta(SITE)))


func _hang(r: Dictionary) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = leaf_mesh()
	mm.instance_count = (r["wins"] as Array).size() * 2
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), ((r["wins"][i / 2] as Array)[0] as Vector3)))
	var out := MultiMeshInstance3D.new()
	out.name = "Shutters"
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visibility_range_end = float(rules().get("shutter_seen_m", 130.0))
	var at := PackedFloat32Array()
	at.resize((r["wins"] as Array).size())
	at.fill(-1.0)
	r["at"] = at
	(r["node"] as Node).add_child(out)
	return out


## One of a window's two leaves (0 left, 1 right), `to` 0 open (not there yet) to 1 closed; the leaf's hinge is its own x 0.
static func leaf_at(win: Array, leaf: int, to: float) -> Transform3D:
	var out: Vector3 = win[1]
	var w := float(win[2]) + 0.1
	var side := Vector3(out.z, 0.0, -out.x)
	var sgn := -1.0 if leaf == 0 else 1.0
	var hinge := (win[0] as Vector3) + side * sgn * w * 0.5 + out * float(rules().get("shutter_off_m", 0.12))
	if to <= 0.0:
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), hinge)
	var ease_in := to * to * (3.0 - 2.0 * to)
	var x := (-side * sgn).rotated(Vector3.UP, sgn * deg_to_rad(115.0) * (1.0 - ease_in))
	return Transform3D(Basis(x * w * 0.5, Vector3.UP * (float(win[3]) + 0.1), x.cross(Vector3.UP)), hinge)


## A leaf of three boards and two battens, one metre high and wide, its hinge at x 0: grown of the craft's own voxels and shades.
func leaf_mesh() -> ArrayMesh:
	if _leaf != null:
		return _leaf
	var craft := Craft.new()
	var p := Craft.Pen.new(craft.pal, 40, 40, 8, 3)
	for k in 3:
		p.fill(p.one(&"plank", k), -8 + k * 5, 0, 0, -8 + k * 5 + (4 if k < 2 else 5), 15, 0)
	p.fill(p.one(&"oak", 0), -8, 2, 1, 7, 3, 1)
	p.fill(p.one(&"oak", 0), -8, 12, 1, 7, 13, 1)
	p.foot = 0
	var off := Vector3(-float(p.cx) + 8.0, -float(p.gy) - 8.0, -float(p.cz) - 0.5)
	Craft.mark_cover(p.vol)
	_leaf = Craft.mesh_of(p.vol, Vector2i.ZERO, Vector2i(p.size.x, p.size.z), VOX, off)
	var ow: Variant = _overworld()
	if ow != null and _leaf != null:
		for si in _leaf.get_surface_count():
			_leaf.surface_set_material(si, (ow as Object).call(&"material"))
	return _leaf


func _overworld() -> Variant:
	var d := get_parent()
	var w: Variant = d.get(&"world") if d != null else null
	var ow: Variant = (w as Object).get(&"overworld") if w is Object and is_instance_valid(w) else null
	return ow if ow is Object and is_instance_valid(ow) else null


## What stands now (tests): {sites, washing: lines' meshes that hang out, boards: windows shut, windows}.
func counts() -> Dictionary:
	var out := {"sites": _rows.size(), "washing": 0, "boards": 0, "windows": 0}
	for r: Dictionary in _rows.values():
		out["windows"] += (r["wins"] as Array).size()
		if is_instance_valid(r["wash"]) and (r["wash"] as Node3D).visible:
			out["washing"] += 1
		if is_instance_valid(r["boards"]):
			for a in (r["at"] as PackedFloat32Array):
				out["boards"] += 1 if a >= 1.0 else 0
	return out


# ------------------------------------------------------------------ a roof for the beasts

## The roof `n` beasts of `species` want: {w, d, cols, rows, gap, long}, {} for those that go under a wall instead.
static func byre_for(species: String, n: int) -> Dictionary:
	var row: Array = (rules().get("byre", {}) as Dictionary).get(species, [])
	if row.is_empty() or n <= 0:
		return {}
	var rows := mini(int(row[2]), n)
	var cols := ceili(float(n) / float(rows))
	return {"w": maxf(float(cols) * float(row[0]) + 0.6, 2.0), "d": float(rows) * float(row[1]) + 0.5, "cols": cols, "rows": rows, "gap": float(row[0]), "long": float(row[1])}


## Where in a pen about `c` it can stand: [middle, yaw], or []. As far out as it goes, its open side to the middle.
## `free`: (point) -> bool, inside the pen and clear.
static func plan_byre(b: Dictionary, c: Vector2, half: Vector2, free: Callable) -> Array:
	var most := maxf(half.x, half.y)
	var far := most
	while far >= 0.0:
		for k in 4:
			var yaw := float(k) * PI * 0.5
			var front := Vector2(sin(yaw), cos(yaw))
			var along := Vector2(front.y, -front.x)
			for s: float in [0.0, 0.5, -0.5]:
				var mid := c - front * far + along * s * far
				if _fits(b, mid, front, along, free):
					return [mid, yaw]
		far -= 0.5
	return []


static func _fits(b: Dictionary, mid: Vector2, front: Vector2, along: Vector2, free: Callable) -> bool:
	var w := float(b["w"]) * 0.5 + 0.15
	var d := float(b["d"]) * 0.5 + 0.15
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO, Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(-0.5, 0.5), Vector2(0.5, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, -0.5)]:
		if not bool(free.call(mid + along * q.x * w + front * q.y * d)):
			return false
	return bool(free.call(mid + front * (d + 0.6)))


## Where the `i`th of them stands under it: [place, yaw].
static func byre_stall(b: Dictionary, at: Array, i: int) -> Array:
	var yaw := float(at[1])
	var front := Vector2(sin(yaw), cos(yaw))
	var along := Vector2(front.y, -front.x)
	var cols := int(b["cols"])
	var x := (float(i % cols) - float(cols - 1) * 0.5) * float(b["gap"])
	@warning_ignore("integer_division")
	var z := (float(int(b["rows"]) - 1) * 0.5 - float(i / cols)) * float(b["long"])
	return [(at[0] as Vector2) + along * x - front * z, yaw + PI]


## The four posts' places in its own frame (x across, z to the open side).
static func byre_posts(b: Dictionary) -> Array[Vector2]:
	var w := float(b["w"]) * 0.5
	var d := float(b["d"]) * 0.5
	return [Vector2(-w, -d), Vector2(w, -d), Vector2(-w, d), Vector2(w, d)]


const FRONT_M := 2.25                    # the eaves: a man walks in
const BACK_M := 1.9


## Worker: its surfaces, made once for each size. Posts of oak, a boarded back, rafters, a thatch that falls to the back.
static func byre_surfaces(b: Dictionary) -> Array:
	var hw := roundi(float(b["w"]) * 8.0)
	var hd := roundi(float(b["d"]) * 8.0)
	var key := "%d %d" % [hw, hd]
	_mutex.lock()
	var had: Variant = _byres.get(key)
	_mutex.unlock()
	if had is Array:
		return had
	var craft := Craft.new()
	craft.surfaces_only = true
	var p := Craft.Pen.new(craft.pal, hw * 2 + 24, 64, hd * 2 + 24, 5)
	var front := roundi(FRONT_M * 16.0)
	var back := roundi(BACK_M * 16.0)
	for x: int in [-hw, hw - 1]:
		p.box(&"oak", x, 0, -hd, x + 1, back, -hd + 1)
		p.box(&"oak", x, 0, hd - 1, x + 1, front, hd)
	for y in range(3, back - 5, 5):                              # boards along the back, a hand apart
		p.fill(p.one(&"plank", y / 5), -hw, y, -hd, hw, y + 3, -hd)
	p.fill(p.one(&"plank", 1), -hw + 3, 6, -hd + 1, hw - 3, 7, -hd + 5)      # the rack
	p.fill(p.one(&"plank", 0), -hw + 3, 8, -hd + 5, hw - 3, 9, -hd + 5)
	for x2 in range(-hw + 3, hw - 2, 2):                          # hay in it, more where nobody has stood yet, and what fell out
		var h0 := VoxelVolume.hash3(x2, hw, 31)
		p.fill(p.one(&"hay", x2), x2, 8, -hd + 1, x2 + 1, 8 + int(h0 * 4.0), -hd + 4)
		if h0 > 0.45:
			p.fill(p.one(&"hay", x2 + 1), x2, 5 - int(h0 * 3.0), -hd + 5, x2, 9, -hd + 5)
	for q in 16:                                                 # litter where they stand, the bars worn pale
		var lx := int((VoxelVolume.hash3(q, hw, 7) - 0.5) * float(2 * hw - 10))
		var lz := int((VoxelVolume.hash3(q, hd, 8) - 0.5) * float(2 * hd - 8))
		p.fill(p.one(&"hay", q), lx, 0, lz, lx + 1 + q % 4, 0, lz + (q / 4) % 2)
	for z in range(-hd - 4, hd + 5):
		var y := roundi(lerpf(float(back), float(front), clampf(float(z + hd) / float(2 * hd), -0.2, 1.2)))
		for x in range(-hw, hw + 1, 12):
			p.fill(p.one(&"oak", 1), x, y, z, x + 1, y + 1, z)
		p.fill(p.one(&"hay", z / 5), -hw - 4, y + 2, z, hw + 4, y + 4, z)
	var made: Dictionary = craft._finish(p)
	var out: Array = made.get("surfaces", [])
	_mutex.lock()
	_byres[key] = out
	_mutex.unlock()
	return out


## Its solid parts: posts, back and roof (a roof to whoever asks the physics what is over him).
static func byre_body(b: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "ByreBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var w := float(b["w"])
	var d := float(b["d"])
	for i in 4:
		var q := byre_posts(b)[i]
		var h := BACK_M if i < 2 else FRONT_M
		_solid(body, Vector3(0.14, h + 0.5, 0.14), Transform3D(Basis.IDENTITY, Vector3(q.x, h * 0.5 - 0.25, q.y)))
	_solid(body, Vector3(w, BACK_M, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, BACK_M * 0.5, -d * 0.5)))
	_solid(body, Vector3(w + 0.5, 0.18, d + 0.5), Transform3D(Basis(Vector3.RIGHT, -atan2(FRONT_M - BACK_M, d)), Vector3(0.0, (FRONT_M + BACK_M) * 0.5 + 0.22, 0.0)))
	return body


static func _solid(body: StaticBody3D, size: Vector3, xf: Transform3D) -> void:
	var sh := BoxShape3D.new()
	sh.size = size
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.transform = xf
	body.add_child(cs)
