class_name StockPens
extends Node3D
## The fences that keep the stock: pens and paddocks of data/ai/yard_animals.json (`pens`), in the valley's own
## post-and-rail (VoxelCraft.boundary_piece, the piece the field boundaries use) on the same 0.5 m lattice.
## It is built after the world and beside it: the site plan, the terrain, the flora and their digests know nothing of
## it. A piece is left out on a road, in the river, on a step in the ground, at a trunk, and in a building or an older
## boundary, so a pen closes against a wall that is there already.
##
## A pen: {"id", "near" (a landmark), "offset" [x, z] m, "half" [x, z] m, "gates" [[side n|e|s|w, metres from the middle,
## width]]}. Its flock names it with "pen".

const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const Overworld := preload("res://world/grammar/voxel_overworld.gd")
const CELL := 0.5
const SOLID_H := 0.95
const STEP_MAX_M := 0.75
const ROAD_M := 1.2
const RIVER_M := 1.5
const DRAW_M := 110.0

var pens: Dictionary = {}          # id -> {centre: Vector2, half: Vector2, pieces, gaps, gates}
var counts := {"pens": 0, "pieces": 0, "left_out": 0, "draws": 0}
## Every piece placed, for tools and tests: {pen, pos: Vector3, post}
var pieces: Array[Dictionary] = []


## `landmarks`: name -> Vector3. `taken`: (Vector2) -> bool, true in a building or a trunk. `nav` gets a box per stretch.
func setup(world: Object, rows: Array, landmarks: Dictionary, nav: TownNav, taken: Callable, visuals: bool) -> void:
	var ow: Variant = world.get(&"overworld") if world != null else null
	var ls: Variant = world.get(&"landscape") if world != null else null
	if not (ow is Object) or not (ls is Object) or (ow as Object).get(&"craft") == null:
		return
	var craft: Object = (ow as Object).get(&"craft")
	var field: Object = (ls as Object).get(&"voxel_field")
	for row: Dictionary in rows:
		var at: Variant = landmarks.get(String(row["near"]), null)
		if not (at is Vector3):
			continue
		var c := Vector2((at as Vector3).x, (at as Vector3).z) + AiData.v2(row.get("offset", [0, 0]))
		c = (c / CELL).round() * CELL
		var half := AiData.v2(row.get("half", [6, 6]))
		_build(String(row["id"]), c, half, row.get("gates", []) as Array, craft, field, ow as Object, nav, taken, visuals)
	counts["pens"] = pens.size()
	counts["pieces"] = pieces.size()


func _build(id: String, c: Vector2, half: Vector2, gates: Array, craft: Object, field: Object, ow: Object, nav: TownNav, taken: Callable, visuals: bool) -> void:
	var batch := Kit.Batch.new()
	var faces := PackedVector3Array()
	var gaps := 0
	var placed := 0
	var origin := Vector3(c.x, 0.0, c.y)
	for side: String in ["n", "e", "s", "w"]:
		var along := Vector2(1, 0) if side in ["n", "s"] else Vector2(0, 1)
		var out := Vector2(0, -1) if side == "n" else (Vector2(0, 1) if side == "s" else (Vector2(1, 0) if side == "e" else Vector2(-1, 0)))
		var reach := half.x if along.x > 0.0 else half.y
		var n := int(round(reach / CELL))
		var stands: Array[int] = []                  # lattice steps from the middle of the side where a piece may stand
		for k in range(-n, n + 1):
			if along.y > 0.0 and absi(k) == n:
				continue                             # the corners belong to the north and south sides
			var p := c + out * (half.y if along.x > 0.0 else half.x) + along * float(k) * CELL
			if _in_gate(side, float(k) * CELL, gates):
				continue
			if _blocked(p, field, taken):
				gaps += 1
				continue
			stands.append(k)
		var from := 0
		for i in stands.size():
			var k := stands[i]
			var last := i + 1 >= stands.size() or stands[i + 1] != k + 1
			var first := i == 0 or stands[i - 1] != k - 1
			if first:
				from = k
			var p := c + out * (half.y if along.x > 0.0 else half.x) + along * float(k) * CELL
			var hr: Vector2 = field.call(&"height_range", p.x, p.y, 0.25, 0.25)
			var post := first or last or k % 4 == 0 or absi(k) == n
			var at := Vector3(p.x, hr.x, p.y)
			if visuals:
				var arr: Array = craft.call(&"boundary_piece", "fence_post" if post else "fence_rail_x", 0 if post else absi(k) % 2)
				batch.add_arrays(arr, Transform3D(Basis(Vector3.UP, 0.0 if along.x > 0.0 else PI * 0.5), at - origin))
			Overworld._box_faces(faces, at - origin - Vector3(0.25, 0.25, 0.25), at - origin + Vector3(0.25, SOLID_H, 0.25))
			pieces.append({"pen": id, "pos": at, "post": post})
			placed += 1
			if last and nav != null:
				var mid := c + out * (half.y if along.x > 0.0 else half.x) + along * float(from + k) * 0.5 * CELL
				var hl := float(k - from + 1) * 0.5 * CELL
				nav.add_box(mid, hl if along.x > 0.0 else 0.15, 0.15 if along.x > 0.0 else hl, Vector2(1, 0), Vector2(0, 1))
	pens[id] = {"centre": c, "half": half, "pieces": placed, "gaps": gaps, "gates": gates}
	counts["left_out"] = int(counts["left_out"]) + gaps
	if not batch.is_empty() and visuals:
		var mi := MeshInstance3D.new()
		mi.name = "Pen_" + id
		mi.mesh = batch.commit(ow.call(&"material"), ow.call(&"glow_material"))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # as the valley's own boundaries
		mi.visibility_range_end = DRAW_M
		mi.visibility_range_end_margin = 10.0
		mi.position = origin
		add_child(mi)
		counts["draws"] = int(counts["draws"]) + mi.mesh.get_surface_count()
	if not faces.is_empty():
		var body := StaticBody3D.new()
		body.name = "PenBody_" + id
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = origin
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		body.add_child(cs)
		add_child(body)


static func _in_gate(side: String, at: float, gates: Array) -> bool:
	for g: Array in gates:
		if String(g[0]) == side and absf(at - float(g[1])) <= float(g[2]) * 0.5:
			return true
	return false


func _blocked(p: Vector2, field: Object, taken: Callable) -> bool:
	if float(field.call(&"road_edge_at", p.x, p.y)) < ROAD_M or float(field.call(&"river_edge_at", p.x, p.y)) < RIVER_M:
		return true
	var hr: Vector2 = field.call(&"height_range", p.x, p.y, 0.25, 0.25)
	if hr.y - hr.x >= STEP_MAX_M or hr.x < float(field.get(&"water_level")) + 0.2:
		return true
	return taken.is_valid() and bool(taken.call(p))


## Whether `p` is inside the pen, at least `pad` from its fence.
func inside(id: String, p: Vector2, pad := 0.0) -> bool:
	if not pens.has(id):
		return false
	var d := (p - (pens[id]["centre"] as Vector2)).abs()
	var h := pens[id]["half"] as Vector2
	return d.x <= h.x - pad and d.y <= h.y - pad


func teardown() -> void:
	pens.clear()
	pieces.clear()
	for c in get_children():
		remove_child(c)
		c.free()
