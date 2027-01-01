class_name FineRooms
extends Node3D
## The furniture of every house, drawn finely where he comes near: one child of each place's node, whichever world, people or town.
##
## Three halves. mark() runs when a house is grown (a worker, once, kept with the prefab): what its builders noted as pieces (RoomPieces) and
## HouseFill told (`meta["set"]`) becomes a list of pieces, each with the way it stands and its own voxels as a few boxes. without() leaves
## these voxels out of what is shown: they stay the body one walks against, sits on and opens. arrays_of() draws the pieces on a worker in the
## manner of the people who live there, by their means and by the house's own seed (FinePieces), so that two houses of one prefab are not
## furnished with the same things. This node does so for the houses he comes near, before he can look in, and lets them go far behind him.
##
## Nothing here asks which place it is or who lives there: a house has a people, means and a seed.

const S := 1.0 / 16.0
const DRAW_M := 48.0                    # from so far a house's things are drawn: nobody makes out a chair through a window there
const DROP_M := 72.0
const TICK_S := 0.2
const AT_ONCE := 2                      # houses being drawn at one time in one place
## What a builder notes as a piece and is the house itself, or lies on it: it stays as its voxels.
const OF_THE_HOUSE: Array[String] = ["stairs", "rail", "door", "half_timber", "wainscot", "timber_face", "panel", "boards", "partition", "mouse_hole", "cobweb", "hearth", "fireplace", "chimney", "ladder",
	"cat", "rat", "sleeper", "skeleton", "boat", "target", "sign", "window", "beam", "post", "pillar", "column", "statue", "floor", "loose_boards"]
const LEAST := 6                        # voxels: what is smaller is no piece
const MOST_BOXES := 220                 # a thing of more boxes than this stays as its voxels (a carved one, a heap)

var _houses: Array = []                 # {xf, set, style, at, node, task, got, mat, glow}
var _mat: Material
var _glow: Material
var _t := 0.0

static var _all: Array[FineRooms] = []
static var drawn := 0                   # tools and tests: how many houses were drawn, and for how long (ms)
static var drawn_ms := 0.0


# ------------------------------------------------------------------ when the house is grown

## Writes meta["fine_set"]: [[kind, o.x, o.y, o.z, u.x, u.z, d.x, d.z, w, deep, high, flat, boxes]], voxels of the volume; `o` the piece's corner at its
## back on the floor, `boxes` [id, x0, y0, z0, x1, y1, z1 ...] what it is of. And meta["fine_under"] [x, y, z, id ..]: what of the house stood there before.
static func mark(vol: VoxelVolume, meta: Dictionary, led: RoomPieces, pal: VoxelPalette) -> void:
	if not is_instance_valid(led):
		return
	var names := {}                        # voxel id -> its stuff's name
	for g: StringName in pal.groups:
		for id: int in pal.groups[g]:
			names[id] = g
	var told: Array = []
	for t: Array in meta.get("set", []):
		if HouseFill.SIZES.has(String(t[0])):
			told.append([t, _box_told(t)])
	var out: Array = []
	var under: Array = []
	for i in led.list.size():
		var p: Dictionary = led.list[i]
		var vox: Dictionary = p["vox"]
		if String(p["kind"]) in OF_THE_HOUSE or String(p["kind"]) in RoomPieces.FLAT or vox.size() < LEAST:
			continue
		var lo := Vector3i.ONE * 9999
		var hi := Vector3i.ONE * -9999
		for q: Vector3i in vox:
			lo = lo.min(q)
			hi = hi.max(q)
		var boxes := boxes_of(vox, names)
		if boxes.size() / 7 > MOST_BOXES:
			continue
		var row: Array = []
		for t2: Array in told:
			if (t2[1] as AABB).grow(0.6).encloses(AABB(Vector3(lo), Vector3(hi - lo + Vector3i.ONE))):
				row = _row_told(t2[0])
				break
		if row.is_empty():
			row = _row_read(vol, String(p["kind"]), lo, hi, vox)
		row.append(_flat(vox, lo))
		row.append(Array(boxes))
		out.append(row)
		for q2: Vector3i in vox:
			var was := led.beneath(q2, {i: true})
			if was != 0:
				under.append_array([q2.x, q2.y, q2.z, was])
	if not out.is_empty():
		meta["fine_set"] = out
		var of := {}
		for r: Array in out:
			for j in range(0, (r[12] as Array).size(), 7):
				var id2 := int(r[12][j])
				if not of.has(str(id2)):
					of[str(id2)] = [String(names.get(id2, "?")), pal.color_of(id2).linear_to_srgb().to_html(false)]
		meta["fine_stuff"] = of
		if not under.is_empty():
			meta["fine_under"] = under


static func _box_told(t: Array) -> AABB:
	var s: Vector3i = HouseFill.SIZES[String(t[0])]
	var r := _row_told(t)
	var o := Vector3(float(r[1]), float(r[2]), float(r[3]))
	var e := o + Vector3(float(r[4]), 0, float(r[5])) * s.x + Vector3(float(r[6]), 0, float(r[7])) * s.y + Vector3(0, s.z, 0)
	return AABB(o, e - o).abs()


## HouseFill's own words (its _tell): the corner's voxel, its length toward +x or +z.
static func _row_told(t: Array) -> Array:
	var s: Vector3i = HouseFill.SIZES[String(t[0])]
	var ax := int(t[4])
	var az := int(t[5])
	return [String(t[0]), int(t[1]) + (1 if ax < 0 else 0), int(t[2]), int(t[3]) + (1 if az < 0 else 0), absi(az), absi(ax), ax, az, s.x, s.y, s.z]


## A piece nobody told of: its box, with its back to the wall it has most of. A bed's back is its head.
static func _row_read(vol: VoxelVolume, kind: String, lo: Vector3i, hi: Vector3i, vox: Dictionary) -> Array:
	var size := hi - lo + Vector3i.ONE
	var best := Vector2i(0, 1)
	var most := 0.0
	for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var n := 0
		var of := 0
		for a in range(0, size.x if d.y != 0 else size.z, 2):
			for y in range(lo.y + 2, hi.y + 1, 3):
				of += 1
				for k in [1, 2]:
					var c := Vector3i(lo.x + a, y, lo.z - k if d.y > 0 else hi.z + k) if d.y != 0 else Vector3i(lo.x - k if d.x > 0 else hi.x + k, y, lo.z + a)
					if c.x >= 0 and c.z >= 0 and c.x < vol.get_size().x and c.z < vol.get_size().z and vol.get_voxel(c.x, c.y, c.z) != 0:
						n += 1
						break
		var share := float(n) / float(maxi(of, 1)) * (1.1 if (size.x if d.y != 0 else size.z) >= (size.z if d.y != 0 else size.x) else 1.0)
		if share > most + 0.05:
			most = share
			best = d
	if FinePieces.thing(kind) == "bed":
		var top := Vector2.ZERO
		var tn := 0
		for q: Vector3i in vox:
			if q.y >= hi.y - 1:
				top += Vector2(q.x, q.z)
				tn += 1
		top = top / float(maxi(tn, 1)) - Vector2(lo.x + hi.x, lo.z + hi.z) * 0.5
		if size.z >= size.x:
			best = Vector2i(0, 1 if top.y <= 0.0 else -1)
		else:
			best = Vector2i(1 if top.x <= 0.0 else -1, 0)
	var u := Vector2i(1, 0) if best.y != 0 else Vector2i(0, 1)
	var o := Vector3i(lo.x if best.x >= 0 else hi.x + 1, lo.y, lo.z if best.y >= 0 else hi.z + 1)
	return [kind, o.x, o.y, o.z, u.x, u.y, best.x, best.y, size.x if best.y != 0 else size.z, size.z if best.y != 0 else size.x, size.y]


## How high the most of its top lies over its foot: what one lies or sits on.
static func _flat(vox: Dictionary, lo: Vector3i) -> int:
	var top := {}
	for q: Vector3i in vox:
		var c := Vector2i(q.x, q.z)
		top[c] = maxi(int(top.get(c, -1)), q.y)
	var n := {}
	var best := lo.y
	for c2: Vector2i in top:
		n[top[c2]] = int(n.get(top[c2], 0)) + 1
		if int(n[top[c2]]) > int(n.get(best, 0)):
			best = top[c2]
	return best - lo.y + 1


## Voxels as boxes of one stuff each, the largest run first along x, then z, then y: [id, x0, y0, z0, x1, y1, z1 ..], ends included.
static func boxes_of(vox: Dictionary, names: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var left := vox.duplicate()
	var keys := left.keys()
	keys.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return a.y < b.y if a.y != b.y else (a.z < b.z if a.z != b.z else a.x < b.x))
	for p: Vector3i in keys:
		if not left.has(p):
			continue
		var g: StringName = names.get(int(left[p]), &"?")
		var x1 := p.x
		while g == names.get(int(left.get(Vector3i(x1 + 1, p.y, p.z), 0)), &""):
			x1 += 1
		var z1 := p.z
		while _all_of(left, Vector3i(p.x, p.y, z1 + 1), Vector3i(x1, p.y, z1 + 1), g, names):
			z1 += 1
		var y1 := p.y
		while _all_of(left, Vector3i(p.x, y1 + 1, p.z), Vector3i(x1, y1 + 1, z1), g, names):
			y1 += 1
		out.append_array(PackedInt32Array([int(left[p]), p.x, p.y, p.z, x1, y1, z1]))
		for y in range(p.y, y1 + 1):
			for z in range(p.z, z1 + 1):
				for x in range(p.x, x1 + 1):
					left.erase(Vector3i(x, y, z))
	return out


static func _all_of(left: Dictionary, a: Vector3i, b: Vector3i, g: StringName, names: Dictionary) -> bool:
	for y in range(a.y, b.y + 1):
		for z in range(a.z, b.z + 1):
			for x in range(a.x, b.x + 1):
				if names.get(int(left.get(Vector3i(x, y, z), 0)), &"") != g:
					return false
	return true


# ------------------------------------------------------------------ when it is made ready to be drawn

## Runs `draw` with the pieces out of `vol`, and puts them back.
static func without(vol: VoxelVolume, meta: Dictionary, draw: Callable) -> Dictionary:
	if not meta.has("fine_set"):
		return draw.call()
	var data := vol.get_data()
	for r: Array in meta["fine_set"]:
		var b: Array = r[12]
		for i in range(0, b.size(), 7):
			vol.fill_box(Vector3i(int(b[i + 1]), int(b[i + 2]), int(b[i + 3])), Vector3i(int(b[i + 4]), int(b[i + 5]), int(b[i + 6])), 0)
	var under: Array = meta.get("fine_under", [])
	for j in range(0, under.size(), 4):
		vol.set_voxel(int(under[j]), int(under[j + 1]), int(under[j + 2]), int(under[j + 3]))
	var out: Dictionary = draw.call()
	vol.set_data(data)
	return out


## What a prefab carries of it: {rows, at}, its numbers packed.
static func of_meta(meta: Dictionary, off: Vector3) -> Dictionary:
	var rows: Array = []
	for r: Array in meta["fine_set"]:
		rows.append([String(r[0]), PackedInt32Array(r.slice(1, 12)), PackedInt32Array(r[12] as Array)])
	return {"rows": rows, "at": off / S, "stuff": meta["fine_stuff"]}


# ------------------------------------------------------------------ drawn

## The things of one house, in its prefab's space: [solid arrays or null, glowing arrays or null, the boxes (voxels) of what stands higher than its body]. Any thread.
static func arrays_of(set_of: Dictionary, style: Dictionary) -> Array:
	var k := FinePieces.craft()
	var at: Vector3 = set_of["at"]
	var solid: Array[AABB] = []
	for r: Array in set_of["rows"]:
		var n: PackedInt32Array = r[1]
		solid.append_array(FinePieces.draw(k, String(r[0]), {"o": Vector3(n[0], n[1], n[2]) + at, "u": Vector3(n[3], 0, n[4]), "d": Vector3(n[5], 0, n[6]), "w": float(n[7]), "deep": float(n[8]), "high": float(n[9]),
			"flat": float(n[10]), "boxes": r[2], "at": at, "stuff": set_of["stuff"]}, style))
	return [null if k.fm.v.is_empty() else k.fm.result()["arrays"], null if k.lit.v.is_empty() else k.lit.result()["arrays"], solid]


## The manner of the house `part` (a site's part) as FinePieces asks it.
static func style_of(part: Dictionary) -> Dictionary:
	var st: Dictionary = part.get("look", part.get("style", {}))
	return FinePieces.of(String(st.get("culture", "hearthfolk")), int(st.get("wealth", 1)), absi(hash([String(part.get("id", "")), int(part.get("seed", 0))])))


## One for a place: `houses` [[transform, a prefab's `fine`, style_of()]]. null where there is none.
static func make(houses: Array, mat: Material, glow_mat: Material) -> FineRooms:
	if houses.is_empty():
		return null
	var n := FineRooms.new()
	n.name = "FineRooms"
	n._mat = mat
	n._glow = glow_mat
	for h: Array in houses:
		n._houses.append({"xf": h[0], "set": h[1], "style": h[2], "node": null, "task": -1, "got": []})
	return n


func _enter_tree() -> void:
	_all.append(self)


func _exit_tree() -> void:
	_all.erase(self)
	for h: Dictionary in _houses:
		if int(h["task"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(h["task"]))
			h["task"] = -1


func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = TICK_S
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		step(cam.global_position)


## One step for an eye at `eye`: what is drawn is hung up, what is near is begun (the nearest first), what is far is let go.
func step(eye: Vector3) -> void:
	var busy := 0
	var next: Dictionary = {}
	var least := DRAW_M
	for h: Dictionary in _houses:
		var far := (global_transform * (h["xf"] as Transform3D)).origin.distance_to(eye)
		if int(h["task"]) >= 0:
			if not WorkerThreadPool.is_task_completed(int(h["task"])):
				busy += 1
				continue
			WorkerThreadPool.wait_for_task_completion(int(h["task"]))
			h["task"] = -1
			_hang(h)
		elif is_instance_valid(h["node"]):
			if far > DROP_M:
				(h["node"] as Node).queue_free()
				h["node"] = null
		elif far < least:
			least = far
			next = h
	if not next.is_empty() and busy < AT_ONCE:
		next["task"] = WorkerThreadPool.add_task(_draw_one.bind(next), false, "a house's furniture")
		if busy + 1 < AT_ONCE:
			_t = 0.0


static func _draw_one(h: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	h["got"] = arrays_of(h["set"], h["style"])
	drawn += 1
	drawn_ms += float(Time.get_ticks_usec() - t0) / 1000.0


func _hang(h: Dictionary) -> void:
	var got: Array = h["got"]
	h["got"] = []
	var n := Node3D.new()
	n.transform = h["xf"]
	for i in 2:
		if typeof(got[i]) == TYPE_NIL:
			continue
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, got[i])
		m.surface_set_material(0, _mat if i == 0 else _glow)
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # (it stands under a roof: the sun does not come to it)
		n.add_child(mi)
	if not (got[2] as Array).is_empty():
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		for b: AABB in got[2]:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = b.size * S
			cs.shape = sh
			cs.position = b.get_center() * S
			body.add_child(cs)
		n.add_child(body)
	add_child(n)
	h["node"] = n


## Whether every house within `reach` of `eye` has its things; a journey opening in a room waits for it.
static func all_hung(eye: Vector3, reach := 20.0) -> bool:
	for n: FineRooms in _all:
		for h: Dictionary in n._houses:
			if not is_instance_valid(h["node"]) and (n.global_transform * (h["xf"] as Transform3D)).origin.distance_to(eye) < reach:
				return false
	return true
